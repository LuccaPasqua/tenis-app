import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

// Situação de cada registro em relação à API.
const statusSynced = 'synced';
const statusCreated = 'created';
const statusUpdated = 'updated';
const statusDeleted = 'deleted';

// Banco SQLite local. As telas sempre leem daqui e o SyncService envia as
// alterações para a API quando tiver internet.
class DatabaseHelper {
  static Database? _database;

  static Future<Database> get database async {
    _database ??= await openDatabase(
      join(await getDatabasesPath(), 'tenis_app.db'),
      version: 1,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: _onCreate,
    );
    return _database!;
  }

  static Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE players (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id   INTEGER,
        name        TEXT NOT NULL,
        img_url     TEXT,
        local_image TEXT,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE events (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id   INTEGER,
        name        TEXT NOT NULL,
        date        TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE event_players (
        event_id  INTEGER NOT NULL REFERENCES events(id) ON DELETE CASCADE,
        player_id INTEGER NOT NULL REFERENCES players(id) ON DELETE CASCADE,
        PRIMARY KEY (event_id, player_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE matches (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        remote_id   INTEGER,
        player_a_id INTEGER NOT NULL REFERENCES players(id),
        player_b_id INTEGER NOT NULL REFERENCES players(id),
        winner_id   INTEGER NOT NULL REFERENCES players(id),
        date        TEXT NOT NULL,
        sync_status TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sets (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        match_id       INTEGER NOT NULL REFERENCES matches(id) ON DELETE CASCADE,
        set_number     INTEGER NOT NULL,
        games_player_a INTEGER NOT NULL,
        games_player_b INTEGER NOT NULL
      )
    ''');
  }
}
