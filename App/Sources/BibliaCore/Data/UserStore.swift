import Foundation
import GRDB

/// ~/Library/Application Support/Biblia/user.sqlite (lectura/escritura, con migraciones).
public final class UserStore {
    public let queue: DatabaseQueue

    public init(path: String) throws {
        queue = try DatabaseQueue(path: path)
        try Self.migrator.migrate(queue)
    }

    /// `folder`: carpeta dentro de Application Support («Biblia» para la app moderna, «Biblia Clásica» para la clásica).
    public static func defaultURL(folder: String = LegacyMigration.newFolder) throws -> URL {
        let dir = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                              appropriateFor: nil, create: true)
            .appendingPathComponent(folder, isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("user.sqlite")
    }

    public static var migrator: DatabaseMigrator {
        var m = DatabaseMigrator()
        m.registerMigration("v1") { db in
            try db.execute(sql: """
                CREATE TABLE history(
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  translation_id TEXT NOT NULL,
                  book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER,
                  kind TEXT NOT NULL CHECK (kind IN ('page','jump')),
                  at REAL NOT NULL);
                CREATE INDEX history_at ON history(at DESC);
                CREATE TABLE search_history(query TEXT PRIMARY KEY, at REAL NOT NULL);
                """)
        }
        m.registerMigration("v2") { db in
            try db.execute(sql: """
                CREATE TABLE highlights(
                  book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
                  color TEXT NOT NULL, updated_at REAL NOT NULL,
                  PRIMARY KEY(book, chapter, verse));
                CREATE TABLE notes(
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  book INTEGER NOT NULL, chapter INTEGER NOT NULL,
                  verse_start INTEGER NOT NULL, verse_end INTEGER NOT NULL,
                  body TEXT NOT NULL, created_at REAL NOT NULL, updated_at REAL NOT NULL);
                CREATE INDEX notes_chapter ON notes(book, chapter);
                CREATE TABLE bookmarks(
                  book INTEGER NOT NULL, chapter INTEGER NOT NULL, verse INTEGER NOT NULL,
                  created_at REAL NOT NULL,
                  PRIMARY KEY(book, chapter, verse));
                """)
        }
        m.registerMigration("v3-plans") { db in
            try db.execute(sql: """
                CREATE TABLE reading_plans(
                  id INTEGER PRIMARY KEY AUTOINCREMENT,
                  title TEXT NOT NULL,
                  subtitle TEXT NOT NULL DEFAULT '',
                  source TEXT NOT NULL DEFAULT 'claude',   -- claude | builtin | manual
                  created_at REAL NOT NULL,
                  started_at REAL,                         -- fecha en que se empezó (día 1), o NULL
                  archived INTEGER NOT NULL DEFAULT 0);
                CREATE TABLE reading_plan_days(
                  plan_id INTEGER NOT NULL REFERENCES reading_plans(id) ON DELETE CASCADE,
                  day INTEGER NOT NULL,                    -- 1-based
                  reference TEXT NOT NULL,                 -- etiqueta legible, p. ej. «Mateo 5–7»
                  note TEXT NOT NULL DEFAULT '',
                  done_at REAL,                            -- NULL si no completado
                  PRIMARY KEY(plan_id, day));
                CREATE INDEX reading_plan_days_plan ON reading_plan_days(plan_id);
                """)
        }
        return m
    }

    public func addHistory(translationId: String, ref: BibleRef, kind: String, at: Date = Date()) throws {
        try queue.write {
            try $0.execute(sql: "INSERT INTO history(translation_id, book, chapter, verse, kind, at) VALUES (?,?,?,?,?,?)",
                           arguments: [translationId, ref.book, ref.chapter, ref.verseFrom, kind, at.timeIntervalSince1970])
        }
    }

    public func recentHistory(limit: Int = 200) throws -> [HistoryEntry] {
        try queue.read { try HistoryEntry.fetchAll($0, sql: "SELECT * FROM history ORDER BY at DESC, id DESC LIMIT ?", arguments: [limit]) }
    }

    public func clearHistory() throws { try queue.write { try $0.execute(sql: "DELETE FROM history") } }

    public static let maxSearches = 50

    /// Guarda la consulta (la más reciente primero; repetida = se actualiza su fecha; máximo 50).
    public func addSearch(_ q: String, at: Date = Date()) throws {
        let q = q.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return }
        try queue.write {
            try $0.execute(sql: "INSERT INTO search_history(query, at) VALUES (?,?) ON CONFLICT(query) DO UPDATE SET at = excluded.at",
                           arguments: [q, at.timeIntervalSince1970])
            try $0.execute(sql: """
                DELETE FROM search_history WHERE query NOT IN
                  (SELECT query FROM search_history ORDER BY at DESC, rowid DESC LIMIT ?)
                """, arguments: [Self.maxSearches])
        }
    }

    public func recentSearches(limit: Int = 50) throws -> [String] {
        try queue.read { try String.fetchAll($0, sql: "SELECT query FROM search_history ORDER BY at DESC, rowid DESC LIMIT ?", arguments: [limit]) }
    }

    public func clearSearches() throws { try queue.write { try $0.execute(sql: "DELETE FROM search_history") } }
}
