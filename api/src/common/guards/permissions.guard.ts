import { CanActivate, ExecutionContext, Injectable, ForbiddenException } from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { PERMISSIONS_KEY, RequiredPermission } from '../decorators/permissions.decorator';
import { DataSource } from 'typeorm';

@Injectable()
export class PermissionsGuard implements CanActivate {
  constructor(
    private reflector: Reflector,
    private dataSource: DataSource,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const requiredPermission = this.reflector.getAllAndOverride<RequiredPermission>(
      PERMISSIONS_KEY,
      [context.getHandler(), context.getClass()],
    );

    if (!requiredPermission) {
      return true;
    }

    const request = context.switchToHttp().getRequest();
    const user = request.user;

    if (!user) {
      throw new ForbiddenException('User context missing');
    }

    // Superadmin bypasses permission checks
    if (user.isSuperAdmin) {
      return true;
    }

    if (!user.roleId) {
      throw new ForbiddenException('User has no role assigned');
    }

    const { menuCode, action } = requiredPermission;
    const actionColumnMap: Record<string, string> = {
      view: 'can_view',
      add: 'can_add',
      edit: 'can_edit',
      delete: 'can_delete',
      print: 'can_print',
      export: 'can_export',
      approve: 'can_approve',
    };

    const actionCol = actionColumnMap[action] || 'can_view';

    const result = await this.dataSource.query(
      `SELECT rp.${actionCol} as permitted
       FROM role_permissions rp
       JOIN menu_items m ON m.id = rp.menu_item_id
       WHERE rp.role_id = $1 AND (m.code = $2 OR m.master_key = $2 OR m.doc_type = $2)
       LIMIT 1`,
      [user.roleId, menuCode],
    );

    if (result && result.length > 0 && result[0].permitted === true) {
      return true;
    }

    throw new ForbiddenException(
      `Permission denied: role lacks '${action}' permission for '${menuCode}'`,
    );
  }
}
