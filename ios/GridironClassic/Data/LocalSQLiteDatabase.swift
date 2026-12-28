import Foundation
import SQLite3

/// Pure on-device SQLite3 database wrapper (`Documents/gridiron16.sqlite`) with
/// WAL journaling and atomic `BEGIN IMMEDIATE ... COMMIT` transactions.
public final class LocalSQLiteDatabase {
    private var db: OpaquePointer?

    public init(filename: String = "gridiron16.sqlite") {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
            ?? URL(fileURLWithPath: NSTemporaryDirectory())
        let dbURL = docs.appendingPathComponent(filename)

        if sqlite3_open(dbURL.path, &db) == SQLITE_OK {
            execute("PRAGMA journal_mode = WAL;")
            execute("PRAGMA synchronous = NORMAL;")
            createTables()
        }
    }

    deinit {
        if let db { sqlite3_close(db) }
    }

    private func createTables() {
        execute("""
        CREATE TABLE IF NOT EXISTS save_blobs (
            key TEXT PRIMARY KEY,
            payload BLOB NOT NULL,
            updated_at REAL NOT NULL
        );
        """)
        execute("""
        CREATE TABLE IF NOT EXISTS kv_metrics (
            metric_key TEXT PRIMARY KEY,
            metric_value INTEGER NOT NULL DEFAULT 0,
            updated_at REAL NOT NULL
        );
        """)
    }

    @discardableResult
    public func execute(_ sql: String) -> Bool {
        guard let db else { return false }
        return sqlite3_exec(db, sql, nil, nil, nil) == SQLITE_OK
    }

    public func saveBlob(key: String, data: Data) {
        guard let db else { return }
        execute("BEGIN IMMEDIATE;")
        let sql = "INSERT INTO save_blobs (key, payload, updated_at) VALUES (?1, ?2, ?3) ON CONFLICT(key) DO UPDATE SET payload = excluded.payload, updated_at = excluded.updated_at;"
        var stmt: OpaquePointer?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            data.withUnsafeBytes { rawBuf in
                if let base = rawBuf.baseAddress {
                    sqlite3_bind_blob(stmt, 2, base, Int32(data.count), nil)
                }
            }
            sqlite3_bind_double(stmt, 3, Date().timeIntervalSince1970)
            sqlite3_step(stmt)
        }
        sqlite3_finalize(stmt)
        execute("COMMIT;")
    }

    public func loadBlob(key: String) -> Data? {
        guard let db else { return nil }
        let sql = "SELECT payload FROM save_blobs WHERE key = ?1 LIMIT 1;"
        var stmt: OpaquePointer?
        var result: Data?
        if sqlite3_prepare_v2(db, sql, -1, &stmt, nil) == SQLITE_OK {
            sqlite3_bind_text(stmt, 1, (key as NSString).utf8String, -1, nil)
            if sqlite3_step(stmt) == SQLITE_ROW {
                if let bytes = sqlite3_column_blob(stmt, 0) {
                    let count = Int(sqlite3_column_bytes(stmt, 0))
                    result = Data(bytes: bytes, count: count)
                }
            }
        }
        sqlite3_finalize(stmt)
        return result
    }
}
