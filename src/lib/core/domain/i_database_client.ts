import type { IDataClient } from './i_data_client';

/**
 * IDatabaseClient extends IDataClient to provide stateful SQL operations.
 * This is used for database drivers like LibSQL, Postgre, etc.
 */
export interface IDatabaseClient extends IDataClient {
	/**
	 * Initialize the database connection.
	 */
	init(): Promise<void>;

	/**
	 * Run a raw SQL query and return rows.
	 */
	query<T>(sql: string, params?: any[]): Promise<T[]>;

	/**
	 * Execute a raw SQL statement (insert/update/delete).
	 */
	execute(sql: string, params?: any[]): Promise<any>;

	/**
	 * Get the underlying connection/client instance for ORM usage (e.g. Drizzle).
	 */
	getClient(): any;
}
