import { Injectable } from '@nestjs/common';
import { DataSource } from 'typeorm';

export interface MenuItemNode {
  id: string;
  parentId: string | null;
  code: string;
  title: string;
  icon: string | null;
  route: string | null;
  module: string;
  sortOrder: number;
  isMaster: boolean;
  masterKey: string | null;
  docType: string | null;
  permissions?: {
    canView: boolean;
    canAdd: boolean;
    canEdit: boolean;
    canDelete: boolean;
    canPrint: boolean;
    canExport: boolean;
    canApprove: boolean;
  };
  children: MenuItemNode[];
}

@Injectable()
export class MenuService {
  constructor(private dataSource: DataSource) {}

  async getUserMenuTree(roleId: string, isSuperAdmin: boolean): Promise<MenuItemNode[]> {
    let items: any[] = [];

    if (isSuperAdmin) {
      items = await this.dataSource.query(
        `SELECT m.id, m.parent_id, m.code, m.title, m.icon, m.route, m.module, 
                m.sort_order, m.is_master, m.master_key, m.doc_type,
                true as can_view, true as can_add, true as can_edit, true as can_delete,
                true as can_print, true as can_export, true as can_approve
         FROM menu_items m
         WHERE m.is_active = true
         ORDER BY m.sort_order ASC, m.title ASC`,
      );
    } else {
      items = await this.dataSource.query(
        `SELECT m.id, m.parent_id, m.code, m.title, m.icon, m.route, m.module, 
                m.sort_order, m.is_master, m.master_key, m.doc_type,
                COALESCE(rp.can_view, false) as can_view,
                COALESCE(rp.can_add, false) as can_add,
                COALESCE(rp.can_edit, false) as can_edit,
                COALESCE(rp.can_delete, false) as can_delete,
                COALESCE(rp.can_print, false) as can_print,
                COALESCE(rp.can_export, false) as can_export,
                COALESCE(rp.can_approve, false) as can_approve
         FROM menu_items m
         LEFT JOIN role_permissions rp ON rp.menu_item_id = m.id AND rp.role_id = $1
         WHERE m.is_active = true AND (m.parent_id IS NULL OR rp.can_view = true)
         ORDER BY m.sort_order ASC, m.title ASC`,
        [roleId],
      );
    }

    return this.buildTree(items);
  }

  async searchPages(query: string, roleId: string, isSuperAdmin: boolean) {
    const q = `%${query.trim()}%`;
    if (isSuperAdmin) {
      return this.dataSource.query(
        `SELECT m.id, m.code, m.title, m.icon, m.route, m.module, m.is_master, m.master_key, m.doc_type
         FROM menu_items m
         WHERE m.is_active = true AND m.route IS NOT NULL AND (m.title ILIKE $1 OR m.code ILIKE $1 OR m.module ILIKE $1)
         ORDER BY m.module, m.title
         LIMIT 20`,
        [q],
      );
    }

    return this.dataSource.query(
      `SELECT m.id, m.code, m.title, m.icon, m.route, m.module, m.is_master, m.master_key, m.doc_type
       FROM menu_items m
       JOIN role_permissions rp ON rp.menu_item_id = m.id AND rp.role_id = $1 AND rp.can_view = true
       WHERE m.is_active = true AND m.route IS NOT NULL AND (m.title ILIKE $2 OR m.code ILIKE $2 OR m.module ILIKE $2)
       ORDER BY m.module, m.title
       LIMIT 20`,
      [roleId, q],
    );
  }

  private buildTree(flatItems: any[]): MenuItemNode[] {
    const map = new Map<string, MenuItemNode>();
    const roots: MenuItemNode[] = [];

    for (const item of flatItems) {
      const node: MenuItemNode = {
        id: item.id,
        parentId: item.parent_id,
        code: item.code,
        title: item.title,
        icon: item.icon,
        route: item.route,
        module: item.module,
        sortOrder: item.sort_order,
        isMaster: item.is_master,
        masterKey: item.master_key,
        docType: item.doc_type,
        permissions: {
          canView: item.can_view ?? false,
          canAdd: item.can_add ?? false,
          canEdit: item.can_edit ?? false,
          canDelete: item.can_delete ?? false,
          canPrint: item.can_print ?? false,
          canExport: item.can_export ?? false,
          canApprove: item.can_approve ?? false,
        },
        children: [],
      };
      map.set(item.id, node);
    }

    for (const item of flatItems) {
      const node = map.get(item.id)!;
      if (item.parent_id && map.has(item.parent_id)) {
        map.get(item.parent_id)!.children.push(node);
      } else {
        roots.push(node);
      }
    }

    return roots;
  }
}
