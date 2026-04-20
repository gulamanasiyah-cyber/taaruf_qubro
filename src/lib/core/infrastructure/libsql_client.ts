import { createClient, type Client } from '@libsql/client';
import type { IDatabaseClient } from '../domain/i_database_client';

/**
 * LibSQLClient implements IDatabaseClient using the @libsql/client library.
 * This can be used with local SQLite files or remote Turso/LibSQL servers.
 */
export class LibSQLClient implements IDatabaseClient {
	private client: Client | null = null;
	private url: string;
	private authToken?: string;

	constructor(url: string, authToken?: string) {
		this.url = url;
		this.authToken = authToken;
	}

	async init(): Promise<void> {
		if (this.client) return;
		this.client = createClient({
			url: this.url,
			authToken: this.authToken
		});
	}

	async get<T>(path: string, options?: any): Promise<T> {
		throw new Error('LibSQLClient: Stateless GET not implemented. Use query instead.');
	}

	async post<T>(path: string, data: any, options?: any): Promise<T> {
		throw new Error('LibSQLClient: Stateless POST not implemented. Use execute instead.');
	}

	async put<T>(path: string, data: any, options?: any): Promise<T> {
		throw new Error('LibSQLClient: Stateless PUT not implemented. Use execute instead.');
	}

	async delete<T>(path: string, options?: any): Promise<T> {
		throw new Error('LibSQLClient: Stateless DELETE not implemented. Use execute instead.');
	}

	async query<T>(sql: string, params?: any[]): Promise<T[]> {
		if (!this.client) await this.init();
		const result = await this.client!.execute({ sql, args: params || [] });
		return result.rows as unknown as T[];
	}

	async execute(sql: string, params?: any[]): Promise<any> {
		if (!this.client) await this.init();
		return await this.client!.execute({ sql, args: params || [] });
	}

	getClient(): Client {
		if (!this.client) {
			throw new Error('LibSQLClient not initialized. Call init() first.');
		}
		return this.client;
	}
}
