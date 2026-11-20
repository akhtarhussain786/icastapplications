export class ApiResponse<T> {
  success: boolean;
  message?: string;
  data?: T;
  meta?: {
    total?: number;
    page?: number;
    limit?: number;
    totalPages?: number;
  };

  static ok<T>(data: T, message?: string, meta?: any): ApiResponse<T> {
    return {
      success: true,
      message,
      data,
      meta,
    };
  }

  static fail<T>(message: string): ApiResponse<T> {
    return {
      success: false,
      message,
    };
  }
}
