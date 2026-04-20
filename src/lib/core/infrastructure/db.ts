import { drizzle } from 'drizzle-orm/libsql';
import { LibSQLClient } from './libsql_client';
import * as schema from './schema';

// In a real app, these would come from environment variables (e.g., $env/static/private)
const DB_URL = process.env.DB_URL || 'file:local.db';
const DB_TOKEN = process.env.DB_TOKEN;

/**
 * Initialize the concrete database client
 */
export const dbClient = new LibSQLClient(DB_URL, DB_TOKEN);

/**
 * Initialize Drizzle ORM with the LibSQL client
 */
await dbClient.init();
export const db = drizzle(dbClient.getClient(), { schema });

/**
 * Export the schema for easy access
 */
export { schema };
