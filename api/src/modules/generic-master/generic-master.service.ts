import {
  Injectable,
  NotFoundException,
  BadRequestException,
} from '@nestjs/common';
import { DataSource } from 'typeorm';

export interface MasterFieldConfig {
  fieldName: string;
  label: string;
  dataType: 'string' | 'number' | 'boolean' | 'date' | 'select' | 'lookup' | 'textarea';
  isRequired: boolean;
  isUnique: boolean;
  lookupMasterKey?: string;
  lookupDisplayField?: string;
  lookupValueField?: string;
  defaultValue?: any;
  selectOptions?: Array<{ label: string; value: any }>;
  gridVisible: boolean;
  gridOrder: number;
  formOrder: number;
  validationRegex?: string;
}

export interface MasterDefinitionConfig {
  masterKey: string;
  title: string;
  tableName: string;
  singularName: string;
  category: string;
  icon?: string;
  fields: MasterFieldConfig[];
}

@Injectable()
export class GenericMasterService {
  constructor(private dataSource: DataSource) {}

  async listMasterDefinitions(): Promise<any[]> {
    return this.dataSource.query(
      `SELECT md.id, md.master_key, md.title, md.table_name, md.singular_name, md.category, md.icon,
              COUNT(mfd.id)::int as field_count
       FROM master_definitions md
       LEFT JOIN master_field_definitions mfd ON mfd.master_id = md.id
       GROUP BY md.id, md.master_key, md.title, md.table_name, md.singular_name, md.category, md.icon
       ORDER BY md.title ASC`,
    );
  }

  async getMasterDefinition(masterKey: string): Promise<MasterDefinitionConfig> {
    const masters = await this.dataSource.query(
      `SELECT * FROM master_definitions WHERE master_key = $1`,
      [masterKey],
    );

    if (!masters || masters.length === 0) {
      throw new NotFoundException(`Master definition '${masterKey}' not found`);
    }

    const master = masters[0];

    // Load configured fields from DB
    const fieldRows = await this.dataSource.query(
      `SELECT * FROM master_field_definitions 
       WHERE master_id = $1 AND is_active = true 
       ORDER BY form_order ASC, field_name ASC`,
      [master.id],
    );

    let fields: MasterFieldConfig[] = [];

    if (fieldRows.length > 0) {
      fields = fieldRows.map((f: any) => ({
        fieldName: f.field_name,
        label: f.label,
        dataType: f.data_type,
        isRequired: f.is_required,
        isUnique: f.is_unique,
        lookupMasterKey: f.lookup_master_key,
        lookupDisplayField: f.lookup_display_field,
        lookupValueField: f.lookup_value_field,
        defaultValue: f.default_value,
        selectOptions: f.select_options,
        gridVisible: f.grid_visible,
        gridOrder: f.grid_order,
        formOrder: f.form_order,
        validationRegex: f.validation_regex,
      }));
    } else {
      // Dynamic introspection from PostgreSQL information_schema
      fields = await this.introspectTableColumns(master.table_name);
    }

    return {
      masterKey: master.master_key,
      title: master.title,
      tableName: master.table_name,
      singularName: master.singular_name,
      category: master.category,
      icon: master.icon,
      fields,
    };
  }

  async listMasterData(
    masterKey: string,
    companyId: string,
    query: {
      page?: number;
      limit?: number;
      search?: string;
      sortBy?: string;
      sortOrder?: 'ASC' | 'DESC';
      filter?: Record<string, any>;
    },
  ) {
    const def = await this.getMasterDefinition(masterKey);
    const tableName = def.tableName;
    const page = Math.max(1, Number(query.page) || 1);
    const limit = Math.max(1, Number(query.limit) || 25);
    const offset = (page - 1) * limit;
    const sortOrder = query.sortOrder === 'ASC' ? 'ASC' : 'DESC';

    // Verify sort column
    const safeSortCol =
      def.fields.find((f) => f.fieldName === query.sortBy)?.fieldName ||
      (await this.hasColumn(tableName, 'created_at') ? 'created_at' : 'id');

    // Build WHERE clauses
    const whereClauses: string[] = [];
    const params: any[] = [];
    let paramIndex = 1;

    // Check if table has company_id
    if (await this.hasColumn(tableName, 'company_id')) {
      whereClauses.push(`company_id = $${paramIndex++}`);
      params.push(companyId);
    }

    // Search query on code / name / description
    if (query.search && query.search.trim()) {
      const searchCols: string[] = [];
      for (const col of ['code', 'name', 'title', 'description']) {
        if (await this.hasColumn(tableName, col)) {
          searchCols.push(`${col} ILIKE $${paramIndex}`);
        }
      }
      if (searchCols.length > 0) {
        whereClauses.push(`(${searchCols.join(' OR ')})`);
        params.push(`%${query.search.trim()}%`);
        paramIndex++;
      }
    }

    const whereStr = whereClauses.length > 0 ? `WHERE ${whereClauses.join(' AND ')}` : '';

    const countRes = await this.dataSource.query(
      `SELECT COUNT(*)::int as total FROM "${tableName}" ${whereStr}`,
      params,
    );
    const total = countRes[0]?.total || 0;

    const items = await this.dataSource.query(
      `SELECT * FROM "${tableName}" ${whereStr} ORDER BY "${safeSortCol}" ${sortOrder} LIMIT $${paramIndex++} OFFSET $${paramIndex++}`,
      [...params, limit, offset],
    );

    return {
      items,
      total,
      page,
      limit,
      totalPages: Math.ceil(total / limit),
    };
  }

  async getMasterRecord(masterKey: string, id: string) {
    const def = await this.getMasterDefinition(masterKey);
    const rows = await this.dataSource.query(
      `SELECT * FROM "${def.tableName}" WHERE id = $1 LIMIT 1`,
      [id],
    );
    if (!rows || rows.length === 0) {
      throw new NotFoundException(`Record with ID ${id} not found in ${def.title}`);
    }
    return rows[0];
  }

  async createMasterRecord(
    masterKey: string,
    companyId: string,
    data: Record<string, any>,
    userId?: string,
  ) {
    const def = await this.getMasterDefinition(masterKey);
    const tableName = def.tableName;

    // Validate required fields
    for (const field of def.fields) {
      if (field.isRequired && (data[field.fieldName] === undefined || data[field.fieldName] === null || data[field.fieldName] === '')) {
        throw new BadRequestException(`Field '${field.label}' is required`);
      }
      if (field.validationRegex && data[field.fieldName]) {
        const regex = new RegExp(field.validationRegex);
        if (!regex.test(String(data[field.fieldName]))) {
          throw new BadRequestException(`Field '${field.label}' has invalid format`);
        }
      }
    }

    const hasCompanyId = await this.hasColumn(tableName, 'company_id');
    const hasCreatedAt = await this.hasColumn(tableName, 'created_at');
    const hasUpdatedAt = await this.hasColumn(tableName, 'updated_at');

    const insertData = { ...data };
    if (hasCompanyId && !insertData.company_id) {
      insertData.company_id = companyId;
    }
    delete insertData.id;

    const keys = Object.keys(insertData);
    const validKeys: string[] = [];
    const values: any[] = [];
    let idx = 1;

    for (const key of keys) {
      if (await this.hasColumn(tableName, key)) {
        validKeys.push(`"${key}"`);
        values.push(insertData[key]);
        idx++;
      }
    }

    const placeholders = values.map((_, i) => `$${i + 1}`).join(', ');
    const query = `INSERT INTO "${tableName}" (${validKeys.join(', ')}) VALUES (${placeholders}) RETURNING *`;

    try {
      const result = await this.dataSource.query(query, values);
      return result[0];
    } catch (err: any) {
      if (err.code === '23505') {
        throw new BadRequestException(`A record with this unique code or identifier already exists.`);
      }
      throw new BadRequestException(err.message);
    }
  }

  async updateMasterRecord(
    masterKey: string,
    id: string,
    companyId: string,
    data: Record<string, any>,
    userId?: string,
  ) {
    const def = await this.getMasterDefinition(masterKey);
    const tableName = def.tableName;

    // Validate existence
    await this.getMasterRecord(masterKey, id);

    const updateData = { ...data };
    delete updateData.id;
    delete updateData.created_at;
    delete updateData.company_id;

    if (await this.hasColumn(tableName, 'updated_at')) {
      updateData.updated_at = new Date();
    }

    const setClauses: string[] = [];
    const values: any[] = [];
    let idx = 1;

    for (const [key, val] of Object.entries(updateData)) {
      if (await this.hasColumn(tableName, key)) {
        setClauses.push(`"${key}" = $${idx++}`);
        values.push(val);
      }
    }

    if (setClauses.length === 0) {
      return this.getMasterRecord(masterKey, id);
    }

    values.push(id);
    const query = `UPDATE "${tableName}" SET ${setClauses.join(', ')} WHERE id = $${idx} RETURNING *`;

    try {
      const result = await this.dataSource.query(query, values);
      return result[0];
    } catch (err: any) {
      if (err.code === '23505') {
        throw new BadRequestException(`A record with this unique code or identifier already exists.`);
      }
      throw new BadRequestException(err.message);
    }
  }

  async deleteMasterRecord(masterKey: string, id: string) {
    const def = await this.getMasterDefinition(masterKey);
    const tableName = def.tableName;

    // If table has is_active, soft-delete; otherwise delete
    if (await this.hasColumn(tableName, 'is_active')) {
      await this.dataSource.query(
        `UPDATE "${tableName}" SET is_active = false WHERE id = $1`,
        [id],
      );
    } else {
      await this.dataSource.query(`DELETE FROM "${tableName}" WHERE id = $1`, [id]);
    }

    return { success: true, id };
  }

  async getMasterLookup(masterKey: string, companyId?: string) {
    const def = await this.getMasterDefinition(masterKey);
    const tableName = def.tableName;

    const hasCode = await this.hasColumn(tableName, 'code');
    const hasName = await this.hasColumn(tableName, 'name');
    const hasTitle = await this.hasColumn(tableName, 'title');
    const hasCompanyId = await this.hasColumn(tableName, 'company_id');
    const hasIsActive = await this.hasColumn(tableName, 'is_active');

    const codeCol = hasCode ? 'code' : 'id';
    const nameCol = hasName ? 'name' : hasTitle ? 'title' : codeCol;

    let whereClause = hasIsActive ? 'WHERE is_active = true' : 'WHERE 1=1';
    const params: any[] = [];

    if (hasCompanyId && companyId) {
      whereClause += ` AND company_id = $1`;
      params.push(companyId);
    }

    const query = `SELECT id, "${codeCol}" as code, "${nameCol}" as name FROM "${tableName}" ${whereClause} ORDER BY "${nameCol}" ASC LIMIT 200`;
    return this.dataSource.query(query, params);
  }

  private async introspectTableColumns(tableName: string): Promise<MasterFieldConfig[]> {
    const cols = await this.dataSource.query(
      `SELECT column_name, data_type, is_nullable, column_default
       FROM information_schema.columns
       WHERE table_schema = 'public' AND table_name = $1
       ORDER BY ordinal_position`,
      [tableName],
    );

    const ignored = ['id', 'company_id', 'created_at', 'updated_at'];
    let order = 1;

    return cols
      .filter((c: any) => !ignored.includes(c.column_name))
      .map((c: any) => {
        let type: MasterFieldConfig['dataType'] = 'string';
        if (['integer', 'numeric', 'bigint', 'double precision', 'real'].includes(c.data_type)) {
          type = 'number';
        } else if (c.data_type === 'boolean') {
          type = 'boolean';
        } else if (['date', 'timestamp without time zone', 'timestamp with time zone'].includes(c.data_type)) {
          type = 'date';
        } else if (c.data_type === 'text') {
          type = 'textarea';
        }

        // Format label from snake_case
        const label = c.column_name
          .split('_')
          .map((w: string) => w.charAt(0).toUpperCase() + w.slice(1))
          .join(' ');

        return {
          fieldName: c.column_name,
          label,
          dataType: type,
          isRequired: c.is_nullable === 'NO' && !c.column_default,
          isUnique: c.column_name === 'code',
          defaultValue: c.column_default,
          gridVisible: ['code', 'name', 'title', 'category', 'status', 'rate'].some((k) =>
            c.column_name.includes(k),
          ),
          gridOrder: order,
          formOrder: order++,
        };
      });
  }

  private async hasColumn(tableName: string, columnName: string): Promise<boolean> {
    const res = await this.dataSource.query(
      `SELECT 1 FROM information_schema.columns WHERE table_name = $1 AND column_name = $2 LIMIT 1`,
      [tableName, columnName],
    );
    return res.length > 0;
  }
}
