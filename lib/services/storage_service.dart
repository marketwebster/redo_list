import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/redo.dart';

class StorageService {
  static Database? _database;
  static const String _tableName = 'redos';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    // Initialize database in default database path
    final databasesPath = await getDatabasesPath();
    final dbPath = join(databasesPath, 'redo_list.db');
    print('Initializing database at path: $dbPath');

    return await openDatabase(
      dbPath,
      version: 8, // Increased version to add lastCheckedTime column
      onCreate: (db, version) async {
        print('Creating database table: $_tableName');
        await db.execute('''
          CREATE TABLE IF NOT EXISTS redos (
            id TEXT PRIMARY KEY,
            title TEXT NOT NULL,
            period INTEGER NOT NULL, 
            isCompleted INTEGER NOT NULL,
            createdAt TEXT NOT NULL,
            priority INTEGER NOT NULL,
            "order" INTEGER NOT NULL DEFAULT 0,
            enableStreak INTEGER NOT NULL DEFAULT 0,
            streakCount INTEGER NOT NULL DEFAULT 0,
            lastCompleted TEXT,
            lastSavedTime TEXT,
            streakIcon INTEGER NOT NULL DEFAULT 0,
            lastCheckedTime TEXT
          )
        ''');
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        print('Upgrading database from version $oldVersion to $newVersion');
        if (oldVersion < 2) {
          try {
            await db.execute('ALTER TABLE $_tableName ADD COLUMN priority INTEGER DEFAULT 2');
            print('Added priority column to $_tableName');
          } catch (e) {
            print('Error adding priority column: $e');
          }
        }
        if (oldVersion < 3) {
          try {
            await db.execute('ALTER TABLE $_tableName ADD COLUMN "order" INTEGER DEFAULT 0');
            print('Added order column to $_tableName');
          } catch (e) {
            print('Error adding order column: $e');
          }
        }
        if (oldVersion < 4) {
          try {
            await db.execute('ALTER TABLE $_tableName ADD COLUMN enableStreak INTEGER DEFAULT 0');
            await db.execute('ALTER TABLE $_tableName ADD COLUMN streakCount INTEGER DEFAULT 0');
            await db.execute('ALTER TABLE $_tableName ADD COLUMN lastCompleted TEXT');
            await db.execute('ALTER TABLE $_tableName ADD COLUMN streakIcon TEXT DEFAULT "StreakIcon.bolt"');
            print('Added streak columns to $_tableName');
          } catch (e) {
            print('Error adding streak columns: $e');
          }
        }
        if (oldVersion < 5) {
          // Version 5 migration code remains the same
          try {
            // Fix for period column - ensure it's stored as INTEGER (enum index)
            List<Map<String, dynamic>> redos = await db.query(_tableName);
            // Update column types for better compatibility
            await db.execute('ALTER TABLE $_tableName RENAME TO ${_tableName}_old');
            await db.execute('''
              CREATE TABLE $_tableName (
                id TEXT PRIMARY KEY,
                title TEXT NOT NULL,
                period INTEGER NOT NULL,
                isCompleted INTEGER NOT NULL,
                createdAt TEXT NOT NULL,
                priority INTEGER NOT NULL,
                "order" INTEGER NOT NULL DEFAULT 0,
                enableStreak INTEGER NOT NULL DEFAULT 0,
                streakCount INTEGER NOT NULL DEFAULT 0,
                lastCompleted TEXT,
                lastSavedTime TEXT,
                streakIcon INTEGER NOT NULL DEFAULT 0
              )
            ''');
            
            // Migrate data with proper types
            for (var oldRedo in redos) {
              try {
                // Convert period from string to integer if needed
                var period = oldRedo['period'];
                if (period is String) {
                  // Convert string period to enum index
                  int periodIndex = TimePeriod.values.indexWhere(
                    (p) => p.toString().split('.').last.toLowerCase() == period.toLowerCase());
                  if (periodIndex >= 0) {
                    oldRedo['period'] = periodIndex;
                  } else {
                    oldRedo['period'] = TimePeriod.daily.index; // Default if can't convert
                  }
                }
                
                // Convert streakIcon from string to integer if needed
                var streakIcon = oldRedo['streakIcon'];
                if (streakIcon is String) {
                  // Convert string streakIcon to enum index
                  int iconIndex = StreakIcon.values.indexWhere(
                    (i) => i.toString().split('.').last.toLowerCase() == 
                           streakIcon.toLowerCase().replaceAll('streakicon.', ''));
                  if (iconIndex >= 0) {
                    oldRedo['streakIcon'] = iconIndex;
                  } else {
                    oldRedo['streakIcon'] = StreakIcon.refresh.index; // Default
                  }
                }
                
                // Ensure numeric fields are actually numbers
                oldRedo['priority'] = oldRedo['priority'] is int ? oldRedo['priority'] : 2;
                oldRedo['order'] = oldRedo['order'] is int ? oldRedo['order'] : DateTime.now().millisecondsSinceEpoch;
                oldRedo['isCompleted'] = oldRedo['isCompleted'] is int ? oldRedo['isCompleted'] : 0;
                oldRedo['enableStreak'] = oldRedo['enableStreak'] is int ? oldRedo['enableStreak'] : 0;
                oldRedo['streakCount'] = oldRedo['streakCount'] is int ? oldRedo['streakCount'] : 0;
                
                // Insert into new table
                await db.insert(_tableName, oldRedo);
              } catch (e) {
                print('Error migrating record ${oldRedo['id']}: $e');
              }
            }
            
            await db.execute('DROP TABLE IF EXISTS ${_tableName}_old');
            print('Successfully migrated data to new table schema');
          } catch (e) {
            print('Error during version 5 migration: $e');
          }
        }
        
        if (oldVersion < 6) {
          try {
            // Add lastSavedTime column if it doesn't exist
            await db.execute('ALTER TABLE $_tableName ADD COLUMN lastSavedTime TEXT');
            print('Added lastSavedTime column to $_tableName');
          } catch (e) {
            print('Error adding lastSavedTime column: $e');
          }
        }
        
        if (oldVersion < 7) {
          try {
            // Ensure lastSavedTime column exists (for any stragglers)
            await db.execute('ALTER TABLE $_tableName ADD COLUMN IF NOT EXISTS lastSavedTime TEXT');
            print('Verified lastSavedTime column in $_tableName');
          } catch (e) {
            print('Error verifying lastSavedTime column: $e');
          }
        }

        if (oldVersion < 8) {
          try {
            // Add lastCheckedTime column
            await db.execute('ALTER TABLE $_tableName ADD COLUMN lastCheckedTime TEXT');
            print('Added lastCheckedTime column to $_tableName');
          } catch (e) {
            print('Error adding lastCheckedTime column: $e');
          }
        }
      },
    );
  }

  Future<List<Redo>> loadRedos() async {
    try {
      final db = await database;
      print('Loading redos from database');
      final List<Map<String, dynamic>> maps = await db.query(_tableName);
      print('Found ${maps.length} redos in database');
      
      final redos = <Redo>[];
      for (var map in maps) {
        try {
          final redo = Redo.fromJson(map);
          redos.add(redo);
        } catch (e) {
          print('Error parsing Redo from JSON: $e');
          print('Problematic JSON: $map');
        }
      }
      
      print('Successfully loaded ${redos.length} redos');
      return redos;
    } catch (e) {
      print('Error loading redos: $e');
      rethrow;
    }
  }

  Future<void> saveRedo(Redo redo) async {
    try {
      final db = await database;
      print('Saving redo: ${redo.title} (${redo.id})');
      print('Redo details: period=${redo.period}, priority=${redo.priority}, isCompleted=${redo.isCompleted}, order=${redo.userOrder}, enableStreak=${redo.enableStreak}, streakCount=${redo.streakCount}');

      final json = redo.toJson();
      print('Redo JSON: $json');

      // Check if the record exists
      final existingCount = Sqflite.firstIntValue(await db.query(
        _tableName,
        columns: ['COUNT(*)'],
        where: 'id = ?',
        whereArgs: [redo.id],
      )) ?? 0;

      if (existingCount > 0) {
        // Update existing record
        final updatedRows = await db.update(
          _tableName,
          json,
          where: 'id = ?',
          whereArgs: [redo.id],
        );
        print('Updated $updatedRows rows for redo: ${redo.title}');
      } else {
        // Insert new record
        final id = await db.insert(_tableName, json);
        print('Inserted new redo with rowid: $id, id: ${redo.id}, title: ${redo.title}');
      }
      
      // Verify the data was saved
      final savedRedo = await db.query(
        _tableName,
        where: 'id = ?',
        whereArgs: [redo.id],
      );
      if (savedRedo.isNotEmpty) {
        print('Verified redo exists in database: ${redo.id}');
      } else {
        print('WARNING: Redo ${redo.id} not found after save attempt!');
      }
    } catch (e, stackTrace) {
      print('Error saving redo: $e');
      print('Stack trace: $stackTrace');
      rethrow;
    }
  }

  Future<void> deleteRedo(String id) async {
    try {
      final db = await database;
      print('Deleting redo with ID: $id');
      final deletedCount = await db.delete(
        _tableName,
        where: 'id = ?',
        whereArgs: [id],
      );
      print('Successfully deleted $deletedCount redo(s) with ID: $id');
    } catch (e) {
      print('Error deleting redo: $e');
      rethrow;
    }
  }

  // Helper method to debug database contents
  Future<void> debugPrintAllRedos() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(_tableName);
      print('===== DATABASE CONTENTS (${maps.length} records) =====');
      for (var map in maps) {
        print('Redo ID: ${map['id']}');
        print('  title: ${map['title']}');
        print('  period: ${map['period']}');
        print('  order: ${map['order']}');
        print('  isCompleted: ${map['isCompleted']}');
        print('  priority: ${map['priority']}');
        print('  streakCount: ${map['streakCount']}');
        print('---');
      }
      print('=======================================');
    } catch (e) {
      print('Error printing redos: $e');
    }
  }

  // Add method to force save all redos at once for consistency
  Future<void> saveAllRedos(List<Redo> redos) async {
    final db = await database;
    final batch = db.batch();
    
    try {
      print('Saving ${redos.length} redos in batch');
      
      // First delete all existing records
      batch.delete(_tableName);
      
      // Then insert all current records
      for (var redo in redos) {
        final json = redo.toJson();
        batch.insert(_tableName, json);
      }
      
      final results = await batch.commit();
      print('Batch save completed. Results: $results');
    } catch (e) {
      print('Error in batch save: $e');
      rethrow;
    }
  }
}