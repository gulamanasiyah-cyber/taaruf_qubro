/**
 * IDataClient defines the interface for stateless CRUD operations.
 * This is useful for REST APIs or simple document storage.
 */
export interface IDataClient {
	get<T>(path: string, options?: any): Promise<T>;
	post<T>(path: string, data: any, options?: any): Promise<T>;
	put<T>(path: string, data: any, options?: any): Promise<T>;
	delete<T>(path: string, options?: any): Promise<T>;
}
