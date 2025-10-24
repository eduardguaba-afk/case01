import 'package:postgres/postgres.dart';
import 'package:casetrack/models.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter/services.dart'; // Import for rootBundle
import 'package:flutter_dotenv/flutter_dotenv.dart'; // Import for dotenv

class DatabaseService {
  Connection? _connection;

  Future<void> connect() async {
    if (_connection == null || !_connection!.isOpen) {
      await dotenv.load(fileName: ".env");
      final dbHost = dotenv.env['DB_HOST'] ?? 'localhost';
      final dbPort = int.tryParse(dotenv.env['DB_PORT'] ?? '5432') ?? 5432;
      final dbName = dotenv.env['DB_NAME'] ?? 'casetrack_db';
      final dbUser = dotenv.env['DB_USER'] ?? 'casetrack_user';
      final dbPassword = dotenv.env['DB_PASSWORD'] ?? 'casetrack_password';

      print("Attempting to connect to database at $dbHost:$dbPort...");
      try {
        _connection = await Connection.open(
            Endpoint(
              host: dbHost,
              port: dbPort,
              database: dbName,
              username: dbUser,
              password: dbPassword,
            ),
            settings: const ConnectionSettings(sslMode: SslMode.disable));
        print("Database connection successful!");

        print("Creating users table...");
        await createUsersTable();
        print("Users table created successfully.");

        print("Creating casos table...");
        await createCasosTable();
        print("Casos table created successfully.");

        print("Creating province summary function...");
        await createProvinceSummaryFunction();
        print("Province summary function created successfully.");
      } catch (e) {
        print("!!!!!!!!!! DATABASE CONNECTION FAILED !!!!!!!!!!");
        print(e);
        rethrow;
      }
    }
  }

  Future<void> close() async {
    if (_connection != null && _connection!.isOpen) {
      await _connection!.close();
    }
  }

  Future<void> syncUser(User user) async {
    await connect();
    final existingUser = await _connection!.execute(
      'SELECT id FROM users WHERE id = \$1',
      parameters: [user.id],
    );

    if (existingUser.isEmpty) {
      await _connection!.execute(
        'INSERT INTO users (id, email) VALUES (\$1, \$2)',
        parameters: [user.id, user.email],
      );
    }
  }

  Future<void> createUsersTable() async {
    await _connection!.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id UUID PRIMARY KEY,
        email TEXT UNIQUE,
        created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
      );
    ''');
  }

  Future<void> createCasosTable() async {
    final sql = await rootBundle.loadString('lib/sql/create_casos_table.sql');
    await _connection!.execute(sql);
  }

  Future<void> createProvinceSummaryFunction() async {
    await _connection!
        .execute('DROP FUNCTION IF EXISTS get_province_case_summary();');
    final sql = await rootBundle
        .loadString('lib/sql/create_province_summary_function.sql');
    await _connection!.execute(sql);
  }

  Future<List<ProvinciaSummary>> getProvinceCaseSummary() async {
    await connect();
    final result =
        await _connection!.execute('SELECT * FROM get_province_case_summary()');
    return result.map((row) {
      final map = row.toColumnMap();
      return ProvinciaSummary.fromJson({
        'provincia': map['provincia_out'],
        'total_casos': map['case_count'],
        'faltas_predominantes': map['predominant_fault'],
        'ultima_fecha_registro': map['last_registered']?.toIso8601String(),
      });
    }).toList();
  }

  Future<List<CasoDisciplinario>> getCasos() async {
    await connect();

    final result = await _connection!
        .execute('SELECT * FROM casos_disciplinarios ORDER BY created_at DESC');

    print('DEBUG: Raw rows received from getCasos query: ${result.length}');

    return result
        .map((row) => CasoDisciplinario.fromJson(row.toColumnMap()))
        .toList();
  }

  Future<CasoDisciplinario> addCaso(CasoDisciplinario caso) async {
    await connect();
    final map = caso.toJson();
    map.remove('id');

    final user = Supabase.instance.client.auth.currentUser;
    if (user != null) {
      map['user_id'] = user.id;
    }

    final columns = map.keys.join(', ');
    final placeholders =
        Iterable.generate(map.keys.length, (i) => '\$${i + 1}').join(', ');
    final values = map.values.toList();

    final result = await _connection!.execute(
      'INSERT INTO casos_disciplinarios ($columns) VALUES ($placeholders) RETURNING *',
      parameters: values,
    );

    return CasoDisciplinario.fromJson(result.first.toColumnMap());
  }

  Future<CasoDisciplinario> updateCaso(CasoDisciplinario caso) async {
    await connect();
    final map = caso.toJson();
    final id = map.remove('id');

    final setClauses = Iterable.generate(
            map.keys.length, (i) => '${map.keys.elementAt(i)} = \$${i + 1}')
        .join(', ');
    final values = map.values.toList();
    values.add(id); // Add id to the end for the WHERE clause

    final result = await _connection!.execute(
      'UPDATE casos_disciplinarios SET $setClauses WHERE id = \$${values.length} RETURNING *',
      parameters: values,
    );

    return CasoDisciplinario.fromJson(result.first.toColumnMap());
  }

  Future<void> softDeleteCaso(String numeroCaso) async {
    await connect();

    final user = Supabase.instance.client.auth.currentUser;

    if (user == null) throw Exception('User not authenticated');

    await _connection!.execute(
      'UPDATE casos_disciplinarios SET eliminado = true, fecha_eliminacion = NOW(), usuario_eliminacion = \$1 WHERE numero_caso = \$2',
      parameters: [user.id, numeroCaso],
    );
  }
}
