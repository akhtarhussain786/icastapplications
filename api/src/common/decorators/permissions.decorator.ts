import { SetMetadata } from '@nestjs/common';

export type PermissionAction = 'view' | 'add' | 'edit' | 'delete' | 'print' | 'export' | 'approve';

export interface RequiredPermission {
  menuCode: string;
  action: PermissionAction;
}

export const PERMISSIONS_KEY = 'permissions';
export const RequirePermission = (menuCode: string, action: PermissionAction) =>
  SetMetadata(PERMISSIONS_KEY, { menuCode, action } as RequiredPermission);
