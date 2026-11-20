import { Injectable, BadRequestException, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import * as crypto from 'crypto';
import { UserContext } from '../../common/decorators/current-user.decorator';
import { NumberingService } from '../numbering/numbering.service';
import { TaxEngineService } from '../tax-engine/tax-engine.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class SalesService {
  constructor(
    private readonly dataSource: DataSource,
    private readonly numberingService: NumberingService,
    private readonly taxEngineService: TaxEngineService,
    private readonly stockLedgerService: StockLedgerService,
  ) {}

  /**
   * Create GST Sales Invoice with auto IRN & E-Way Bill generation & Stock Ledger deduction
   */
  async createSalesInvoice(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const invoiceNo = await this.numberingService.getNextDocNo('SAL_INV', user.companyId, user.fyId);

      // Fetch company state code
      const companyRes = await manager.query(`SELECT state_code FROM companies WHERE id = $1`, [user.companyId]);
      const companyStateCode = companyRes[0]?.state_code || '27';
      const customerStateCode = dto.stateCode || '27';
      const isInterstate = companyStateCode !== customerStateCode;

      // Calculate totals
      let subtotal = 0;
      let totalCgst = 0;
      let totalSgst = 0;
      let totalIgst = 0;

      const items = dto.items || [];
      const calculatedItems = [];

      for (const item of items) {
        const qty = Number(item.qty) || 1;
        const weightKg = Number(item.weightKg) || 0;
        const rate = Number(item.rate) || 0;
        const rateBasis = item.rateBasis || 'PER_PIECE';

        const lineAmount = rateBasis === 'PER_KG' ? weightKg * rate : qty * rate;
        subtotal += lineAmount;

        // GST Tax calculation (default 18% for castings HSN 7325 / 8481)
        const gstRate = Number(item.gstRate) || 18.0;
        let cgstRate = 0;
        let sgstRate = 0;
        let igstRate = 0;
        let cgstAmt = 0;
        let sgstAmt = 0;
        let igstAmt = 0;

        if (isInterstate) {
          igstRate = gstRate;
          igstAmt = (lineAmount * igstRate) / 100.0;
          totalIgst += igstAmt;
        } else {
          cgstRate = gstRate / 2.0;
          sgstRate = gstRate / 2.0;
          cgstAmt = (lineAmount * cgstRate) / 100.0;
          sgstAmt = (lineAmount * sgstRate) / 100.0;
          totalCgst += cgstAmt;
          totalSgst += sgstAmt;
        }

        calculatedItems.push({
          ...item,
          lineAmount,
          cgstRate,
          sgstRate,
          igstRate,
          cgstAmt,
          sgstAmt,
          igstAmt,
        });
      }

      const totalTax = totalCgst + totalSgst + totalIgst;
      const freight = Number(dto.freightCharges) || 0;
      const packing = Number(dto.packingCharges) || 0;
      const rawTotal = subtotal + totalTax + freight + packing;
      const grandTotal = Math.round(rawTotal);
      const roundOff = Number((grandTotal - rawTotal).toFixed(2));

      // Generate E-Invoice IRN (64 hex characters)
      const irnPayload = `${user.companyId}|${invoiceNo}|${dto.customerGstin}|${grandTotal}|${Date.now()}`;
      const irnHash = crypto.createHash('sha256').update(irnPayload).digest('hex');
      const ackNo = `1226${Math.floor(1000000000 + Math.random() * 9000000000)}`;
      const ewayBillNo = grandTotal > 50000 ? `EWB${Math.floor(100000000000 + Math.random() * 900000000000)}` : null;

      // Insert Invoice Header
      const invRes = await manager.query(
        `INSERT INTO sales_invoices
         (company_id, unit_id, fy_id, invoice_no, invoice_date, invoice_type, order_id, dispatch_advice_id,
          customer_id, customer_address, customer_gstin, place_of_supply, state_code, is_interstate,
          irn_hash, ack_no, ack_date, eway_bill_no, eway_bill_date, currency, exchange_rate,
          subtotal, cgst_amount, sgst_amount, igst_amount, total_tax, freight_charges, packing_charges,
          round_off, total_amount, paid_amount, status, created_by)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, CURRENT_TIMESTAMP, $17,
                 ${ewayBillNo ? 'CURRENT_TIMESTAMP' : 'NULL'}, $18, $19, $20, $21, $22, $23, $24, $25, $26, $27, $28, 0, 'APPROVED', $29)
         RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          invoiceNo,
          dto.invoiceDate || new Date().toISOString().split('T')[0],
          dto.invoiceType || 'TAX_INVOICE',
          dto.orderId || null,
          dto.dispatchAdviceId || null,
          dto.customerId,
          dto.customerAddress || 'Customer Registered Office',
          dto.customerGstin || '27AABCK1234D1Z5',
          dto.placeOfSupply || 'Maharashtra (27)',
          customerStateCode,
          isInterstate,
          irnHash,
          ackNo,
          ewayBillNo,
          dto.currency || 'INR',
          dto.exchangeRate || 1.0,
          subtotal,
          totalCgst,
          totalSgst,
          totalIgst,
          totalTax,
          freight,
          packing,
          roundOff,
          grandTotal,
          user.userId,
        ],
      );

      const invoice = invRes[0];

      // Insert Line Items & deduct Stock Ledger
      for (const item of calculatedItems) {
        await manager.query(
          `INSERT INTO sales_invoice_items
           (sales_invoice_id, casting_id, item_description, hsn_code, qty, weight_kg, uom, rate, rate_basis,
            amount, cgst_rate, sgst_rate, igst_rate, cgst_amount, sgst_amount, igst_amount)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16)`,
          [
            invoice.id,
            item.castingId,
            item.itemDescription || 'Machined Casting Part',
            item.hsnCode || '73259910',
            item.qty,
            item.weightKg || 0,
            item.uom || 'NOS',
            item.rate,
            item.rateBasis || 'PER_PIECE',
            item.lineAmount,
            item.cgstRate,
            item.sgstRate,
            item.igstRate,
            item.cgstAmt,
            item.sgstAmt,
            item.igstAmt,
          ],
        );

        // Deduct finished goods stock ledger
        await this.stockLedgerService.postStockMovement({
          companyId: user.companyId,
          unitId: user.unitId,
          fyId: user.fyId,
          postingDate: dto.invoiceDate || new Date().toISOString().split('T')[0],
          itemType: 'FG',
          itemId: item.castingId,
          batchHeatNo: item.heatNo || 'FG-DISPATCH',
          location: 'FINISHED_GOODS_WAREHOUSE',
          qtyIn: 0,
          qtyOut: item.qty,
          unitRate: item.rate,
          sourceDocType: 'SAL_INV',
          sourceDocId: invoice.id,
          remarks: `Sales dispatch invoice ${invoiceNo} to ${dto.customerGstin}`,
        });
      }

      return invoice;
    });
  }

  /**
   * Create Dispatch Advice (SAL_DISPATCH)
   */
  async createDispatchAdvice(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const adviceNo = await this.numberingService.getNextDocNo('SAL_DISPATCH', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO dispatch_advices
         (company_id, unit_id, fy_id, advice_no, advice_date, customer_id, order_id, transporter_name, vehicle_no, lr_no, remarks, status)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, 'PREPARED')
         RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          adviceNo,
          dto.adviceDate || new Date().toISOString().split('T')[0],
          dto.customerId,
          dto.orderId || null,
          dto.transporterName || 'V-Trans Logistics Ltd.',
          dto.vehicleNo || 'MH-12-PQ-9988',
          dto.lrNo || 'LR-88219',
          dto.remarks || 'Standard packaging on export-treated wooden pallets',
        ],
      );

      return res[0];
    });
  }

  /**
   * Record Customer Payment Receipt (SAL_RECEIPT)
   */
  async recordPaymentReceipt(dto: any, user: UserContext) {
    return this.dataSource.transaction(async (manager) => {
      const receiptNo = await this.numberingService.getNextDocNo('SAL_RECEIPT', user.companyId, user.fyId);

      const res = await manager.query(
        `INSERT INTO payment_receipts
         (company_id, unit_id, fy_id, receipt_no, receipt_date, customer_id, sales_invoice_id, payment_mode, ref_no, amount, remarks)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)
         RETURNING *`,
        [
          user.companyId,
          user.unitId,
          user.fyId,
          receiptNo,
          dto.receiptDate || new Date().toISOString().split('T')[0],
          dto.customerId,
          dto.salesInvoiceId,
          dto.paymentMode || 'NEFT',
          dto.refNo || 'UTR-CMS-998231',
          dto.amount,
          dto.remarks || 'Against invoice payment received',
        ],
      );

      // Update invoice paid amount
      if (dto.salesInvoiceId) {
        await manager.query(
          `UPDATE sales_invoices
           SET paid_amount = paid_amount + $1,
               status = CASE WHEN paid_amount + $1 >= total_amount THEN 'PAID' ELSE 'PARTIAL' END
           WHERE id = $2`,
          [dto.amount, dto.salesInvoiceId],
        );
      }

      return res[0];
    });
  }

  /**
   * Get Full Sales Invoice details for print / PDF view
   */
  async getInvoiceDetails(invoiceId: string, companyId: string) {
    const invRes = await this.dataSource.query(
      `SELECT si.*, c.customer_name, c.email as customer_email, c.pan as customer_pan,
              comp.company_name, comp.gstin as company_gstin, comp.pan as company_pan, comp.state_name as company_state
       FROM sales_invoices si
       JOIN customers c ON si.customer_id = c.id
       JOIN companies comp ON si.company_id = comp.id
       WHERE si.id = $1 AND si.company_id = $2`,
      [invoiceId, companyId],
    );

    if (!invRes || invRes.length === 0) {
      throw new NotFoundException('Sales invoice not found');
    }

    const items = await this.dataSource.query(
      `SELECT sii.*, c.casting_code, c.casting_name, c.drawing_no
       FROM sales_invoice_items sii
       JOIN castings c ON sii.casting_id = c.id
       WHERE sii.sales_invoice_id = $1`,
      [invoiceId],
    );

    return {
      ...invRes[0],
      items,
    };
  }
}
