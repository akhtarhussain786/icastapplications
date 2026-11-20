import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

export interface TaxCalculationInput {
  companyId: string;
  unitStateCode: string;
  partyStateCode: string;
  taxableAmount: number;
  hsnCode?: string;
  templateId?: string;
}

export interface TaxCalculationResult {
  taxableAmount: number;
  isInterstate: boolean;
  templateCode: string;
  templateName: string;
  totalRate: number;
  cgstRate: number;
  sgstRate: number;
  igstRate: number;
  cessRate: number;
  cgstAmount: number;
  sgstAmount: number;
  igstAmount: number;
  cessAmount: number;
  totalTax: number;
  totalAmount: number;
}

@Injectable()
export class TaxEngineService {
  constructor(private dataSource: DataSource) {}

  async calculateTax(input: TaxCalculationInput): Promise<TaxCalculationResult> {
    const {
      companyId,
      unitStateCode,
      partyStateCode,
      taxableAmount,
      hsnCode,
      templateId,
    } = input;

    let template: any = null;

    // 1. Template by ID
    if (templateId) {
      const res = await this.dataSource.query(
        `SELECT * FROM gst_tax_templates WHERE id = $1`,
        [templateId],
      );
      if (res && res.length > 0) template = res[0];
    }

    // 2. Lookup via HSN mapping
    if (!template && hsnCode) {
      const hsnRes = await this.dataSource.query(
        `SELECT t.* FROM hsn_code_gst_template_mappings m
         JOIN gst_tax_templates t ON t.id = m.gst_tax_template_id
         WHERE m.hsn_code = $1
         LIMIT 1`,
        [hsnCode.trim()],
      );
      if (hsnRes && hsnRes.length > 0) template = hsnRes[0];
    }

    // 3. Fallback to default 18% template
    if (!template) {
      const defRes = await this.dataSource.query(
        `SELECT * FROM gst_tax_templates WHERE code = 'GST18' LIMIT 1`,
      );
      if (defRes && defRes.length > 0) {
        template = defRes[0];
      } else {
        template = {
          code: 'GST18',
          name: 'GST 18%',
          cgst_rate: 9,
          sgst_rate: 9,
          igst_rate: 18,
          cess_rate: 0,
        };
      }
    }

    const cleanUnitState = (unitStateCode || '27').trim();
    const cleanPartyState = (partyStateCode || '27').trim();
    const isInterstate = cleanUnitState !== cleanPartyState;

    const baseIgstRate = Number(template.igst_rate) || 18;
    const baseCessRate = Number(template.cess_rate) || 0;

    let cgstRate = 0;
    let sgstRate = 0;
    let igstRate = 0;

    if (isInterstate) {
      igstRate = baseIgstRate;
    } else {
      cgstRate = Number(template.cgst_rate) || baseIgstRate / 2;
      sgstRate = Number(template.sgst_rate) || baseIgstRate / 2;
    }

    const round2 = (num: number) => Math.round((num + Number.EPSILON) * 100) / 100;

    const cgstAmount = isInterstate ? 0 : round2((taxableAmount * cgstRate) / 100);
    const sgstAmount = isInterstate ? 0 : round2((taxableAmount * sgstRate) / 100);
    const igstAmount = isInterstate ? round2((taxableAmount * igstRate) / 100) : 0;
    const cessAmount = baseCessRate > 0 ? round2((taxableAmount * baseCessRate) / 100) : 0;

    const totalTax = round2(cgstAmount + sgstAmount + igstAmount + cessAmount);
    const totalAmount = round2(taxableAmount + totalTax);

    return {
      taxableAmount,
      isInterstate,
      templateCode: template.code,
      templateName: template.name,
      totalRate: isInterstate ? igstRate : cgstRate + sgstRate,
      cgstRate,
      sgstRate,
      igstRate,
      cessRate: baseCessRate,
      cgstAmount,
      sgstAmount,
      igstAmount,
      cessAmount,
      totalTax,
      totalAmount,
    };
  }

  async listTemplates(companyId?: string) {
    return this.dataSource.query(
      `SELECT * FROM gst_tax_templates WHERE is_active = true ORDER BY igst_rate ASC`,
    );
  }

  async listHsnMappings(companyId?: string) {
    return this.dataSource.query(
      `SELECT m.*, t.code as template_code, t.name as template_name, t.igst_rate
       FROM hsn_code_gst_template_mappings m
       LEFT JOIN gst_tax_templates t ON t.id = m.gst_tax_template_id
       WHERE m.is_active = true
       ORDER BY m.hsn_code ASC`,
    );
  }
}
