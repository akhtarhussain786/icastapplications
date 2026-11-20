import { Injectable, NotFoundException } from '@nestjs/common';
import { DataSource } from 'typeorm';

export interface PermissionUpdateItem {
  menuItemId: string;
  canView: boolean;
  canAdd: boolean;
  canEdit: boolean;
  canDelete: boolean;
  canPrint: boolean;
  canExport: boolean;
  canApprove: boolean;
}

@Injectable()
export class PermissionsService {
  constructor(private dataSource: DataSource) {}

  async getRolePermissions(roleId: string) {
    const role = await this.dataSource.query(`SELECT id, code, name FROM roles WHERE id = $1`, [
      roleId,
    ]);
    if (!role || role.length === 0) {
      throw new NotFoundException('Role not found');
    }

    const permissions = await this.dataSource.query(
      `SELECT m.id as menu_item_id, m.code, m.title, m.module, m.parent_id,
              COALESCE(rp.can_view, false) as can_view,
              COALESCE(rp.can_add, false) as can_add,
              COALESCE(rp.can_edit, false) as can_edit,
              COALESCE(rp.can_delete, false) as can_delete,
              COALESCE(rp.can_print, false) as can_print,
              COALESCE(rp.can_export, false) as can_export,
              COALESCE(rp.can_approve, false) as can_approve
       FROM menu_items m
       LEFT JOIN role_permissions rp ON rp.menu_item_id = m.id AND rp.role_id = $1
       WHERE m.is_active = true
       ORDER BY m.module, m.sort_order, m.title`,
      [roleId],
    );

    return {
      role: role[0],
      permissions,
    };
  }

  async updateRolePermissions(roleId: string, updates: PermissionUpdateItem[]) {
    await this.dataSource.transaction(async (manager) => {
      for (const item of updates) {
        await manager.query(
          `INSERT INTO role_permissions (role_id, menu_item_id, can_view, can_add, can_edit, can_delete, can_print, can_export, can_approve)
           VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
           ON CONFLICT (role_id, menu_item_id) DO UPDATE
           SET can_view = EXCLUDED.can_view,
               can_add = EXCLUDED.can_add,
               can_edit = EXCLUDED.can_edit,
               can_delete = EXCLUDED.can_delete,
               can_print = EXCLUDED.can_print,
               can_export = EXCLUDED.can_export,
               can_approve = EXCLUDED.can_approve`,
          [
            roleId,
            item.menuItemId,
            item.canView,
            item.canAdd,
            item.canEdit,
            item.canDelete,
            item.canPrint,
            item.canExport,
            item.canApprove,
          ],
        );
      }
    });

    return { success: true, count: updates.length };
  }

  async getMyPermissions(roleId: string, isSuperAdmin: boolean) {
    if (isSuperAdmin) {
      return {
        isSuperAdmin: true,
        permissions: {},
      };
    }

    const rows = await this.dataSource.query(
      `SELECT m.code, rp.can_view, rp.can_add, rp.can_edit, rp.can_delete, rp.can_print, rp.can_export, rp.can_approve
       FROM role_permissions rp
       JOIN menu_items m ON m.id = rp.menu_item_id
       WHERE rp.role_id = $1`,
      [roleId],
    );

    const map: Record<string, any> = {};
    for (const r of rows) {
      map[r.code] = {
        canView: r.can_view,
        canAdd: r.can_add,
        canEdit: r.can_edit,
        canDelete: r.can_delete,
        canPrint: r.can_print,
        canExport: r.can_export,
        canApprove: r.can_approve,
      };
    }

    return {
      isSuperAdmin: false,
      permissions: map,
    };
  }
}
