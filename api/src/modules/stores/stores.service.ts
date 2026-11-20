import { Injectable, NotFoundException, BadRequestException } from '@nestjs/common';
import { DataSource } from 'typeorm';
import { NumberingService } from '../numbering/numbering.service';
import { StockLedgerService } from '../stock-ledger/stock-ledger.service';

@Injectable()
export class StoresService {
  constructor(
    private dataSource: DataSource,
    private numberingService: NumberingService,
    private stockService: StockLedgerService,
  ) {}

  // =========================================================================
  // MATERIAL INWARD - GRN BATCHWISE
  // =========================================================================

  async createGRNBatchwise(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const grnNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        'GRN',
        manager,
      );

      const header = body.header || {};
      const items = body.items || [];

      const grnRes = await manager.query(
        `INSERT INTO material_inward_grn (
          company_id, unit_id, fy_id, grn_no, grn_date, po_id, supplier_id,
          challan_no, challan_date, vehicle_no, transporter, status, remarks, created_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, 'APPROVED', $12, $13)
        RETURNING *`,
        [
          user.companyId,
          header.unit_id || user.unitId,
          user.fyId,
          grnNo,
          header.grn_date || new Date(),
          header.po_id || null,
          header.supplier_id,
          header.challan_no || '',
          header.challan_date || null,
          header.vehicle_no || '',
          header.transporter || '',
          header.remarks || '',
          user.userId,
        ],
      );

      const createdGRN = grnRes[0];

      for (const item of items) {
        const receivedQty = Number(item.received_qty) || 0;
        const acceptedQty = Number(item.accepted_qty) || receivedQty;
        const rejectedQty = Number(item.rejected_qty) || 0;
        const rate = Number(item.rate) || 0;

        await manager.query(
          `INSERT INTO grn_items (
            grn_id, po_item_id, item_id, batch_heat_no, received_qty,
            accepted_qty, rejected_qty, uom, rate, location_id, remarks
          ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11)`,
          [
            createdGRN.id,
            item.po_item_id || null,
            item.item_id,
            item.batch_heat_no || `BATCH-${Date.now().toString().slice(-6)}`,
            receivedQty,
            acceptedQty,
            rejectedQty,
            item.uom || 'KG',
            rate,
            item.location_id || null,
            item.remarks || '',
          ],
        );

        // Update received qty on PO item if linked
        if (item.po_item_id) {
          await manager.query(
            `UPDATE po_items SET received_qty = received_qty + $1 WHERE id = $2`,
            [acceptedQty, item.po_item_id],
          );
        }

        // Post accepted quantity to stock ledger
        if (acceptedQty > 0) {
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: item.item_id,
              itemCode: item.item_code || 'RM',
              itemName: item.item_name || 'Raw Material',
              stockType: item.stock_type || 'RM',
              batchHeatNo: item.batch_heat_no || `BATCH-${Date.now().toString().slice(-6)}`,
              qtyIn: acceptedQty,
              qtyOut: 0,
              uom: item.uom || 'KG',
              rate: rate,
              amount: acceptedQty * rate,
              sourceDocType: 'GRN',
              sourceDocId: createdGRN.id,
              sourceDocNo: grnNo,
              userId: user.userId,
            },
            manager,
          );
        }

        // Record RM Rejection if rejectedQty > 0
        if (rejectedQty > 0) {
          await manager.query(
            `INSERT INTO rm_rejections (company_id, unit_id, rejection_no, grn_id, item_id, qty, status)
             VALUES ($1, $2, $3, $4, $5, $6, 'DRAFT')`,
            [user.companyId, user.unitId, `REJ-${grnNo}`, createdGRN.id, item.item_id, rejectedQty],
          );
        }
      }

      return {
        grn: createdGRN,
        grnNo,
      };
    });
  }

  // =========================================================================
  // MATERIAL ISSUE (To Furnace Melting / Core Shop / Job Work)
  // =========================================================================

  async createMaterialIssue(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const issueNo = await this.numberingService.generateNextDocNo(
        user.companyId,
        user.fyId,
        'ISSUE',
        manager,
      );

      const header = body.header || {};
      const items = body.items || [];

      const issueRes = await manager.query(
        `INSERT INTO material_issues (
          company_id, unit_id, fy_id, issue_no, issue_date, department_id,
          cost_center_id, issue_type, heat_no, status, remarks, created_by
        ) VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, 'APPROVED', $10, $11)
        RETURNING *`,
        [
          user.companyId,
          header.unit_id || user.unitId,
          user.fyId,
          issueNo,
          header.issue_date || new Date(),
          header.department_id || null,
          header.cost_center_id || null,
          header.issue_type || 'PRODUCTION',
          header.heat_no || null,
          header.remarks || '',
          user.userId,
        ],
      );

      const createdIssue = issueRes[0];

      for (const item of items) {
        const qty = Number(item.qty) || 0;
        const rate = Number(item.rate) || 0;

        if (qty > 0) {
          // Check stock balance
          const balance = await this.stockService.getBalance(
            user.companyId,
            user.unitId,
            item.item_id,
            item.batch_heat_no,
          );

          if (balance.currentBalance < qty) {
            throw new BadRequestException(
              `Insufficient stock for item ${item.item_code || item.item_id}. Available: ${balance.currentBalance}, Requested: ${qty}`,
            );
          }

          await manager.query(
            `INSERT INTO material_issue_items (issue_id, item_id, batch_heat_no, qty, uom, rate, amount)
             VALUES ($1, $2, $3, $4, $5, $6, $7)`,
            [createdIssue.id, item.item_id, item.batch_heat_no || '', qty, item.uom || 'KG', rate, qty * rate],
          );

          // Post deduction to stock ledger
          await this.stockService.postEntry(
            {
              companyId: user.companyId,
              unitId: user.unitId,
              fyId: user.fyId,
              itemId: item.item_id,
              itemCode: item.item_code || 'RM',
              itemName: item.item_name || '',
              stockType: item.stock_type || 'RM',
              batchHeatNo: item.batch_heat_no,
              qtyIn: 0,
              qtyOut: qty,
              uom: item.uom || 'KG',
              rate: rate,
              amount: qty * rate,
              sourceDocType: 'ISSUE',
              sourceDocId: createdIssue.id,
              sourceDocNo: issueNo,
              userId: user.userId,
            },
            manager,
          );
        }
      }

      return {
        issue: createdIssue,
        issueNo,
      };
    });
  }

  // =========================================================================
  // OPENING STOCK POSTING
  // =========================================================================

  async postOpeningStock(body: any, user: any) {
    return this.dataSource.transaction(async (manager) => {
      const items = body.items || [];
      const stockType = body.stockType || 'RM';

      for (const item of items) {
        const qty = Number(item.qty) || 0;
        const rate = Number(item.rate) || 0;

        await manager.query(
          `INSERT INTO opening_stocks (company_id, unit_id, stock_type, item_id, batch_heat_no, qty, rate, amount)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8)`,
          [user.companyId, user.unitId, stockType, item.item_id, item.batch_heat_no || 'OPENING', qty, rate, qty * rate],
        );

        await this.stockService.postEntry(
          {
            companyId: user.companyId,
            unitId: user.unitId,
            fyId: user.fyId,
            itemId: item.item_id,
            itemCode: item.item_code || 'OP',
            itemName: item.item_name || '',
            stockType: stockType,
            batchHeatNo: item.batch_heat_no || 'OPENING',
            qtyIn: qty,
            qtyOut: 0,
            uom: item.uom || 'KG',
            rate: rate,
            amount: qty * rate,
            sourceDocType: 'OPENING_STOCK',
            sourceDocId: user.companyId,
            sourceDocNo: `OP-${stockType}`,
            userId: user.userId,
          },
          manager,
        );
      }

      return { success: true, count: items.length };
    });
  }

  // Pending POs for GRN Receipt
  async getPendingPOs(companyId: string) {
    return this.dataSource.query(
      `SELECT po.id as po_id, po.po_no, po.po_date, po.supplier_id, s.name as supplier_name,
              poi.id as po_item_id, poi.item_id, poi.item_code, poi.item_name, poi.uom,
              poi.qty, poi.received_qty, (poi.qty - poi.received_qty) as pending_qty, poi.rate
       FROM purchase_orders po
       JOIN po_items poi ON poi.po_id = po.id
       LEFT JOIN suppliers s ON s.id = po.supplier_id
       WHERE po.company_id = $1 AND po.status = 'APPROVED' AND (poi.received_qty < poi.qty)
       ORDER BY po.po_date DESC`,
      [companyId],
    );
  }
}
