import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/product.dart';
import '../models/customer.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('sari_sari_pos.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);
    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future _createDB(Database db, int version) async {
    await db.execute('PRAGMA foreign_keys = ON');

    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        category TEXT,
        retail_price REAL NOT NULL,
        wholesale_price REAL,
        wholesale_qty_equivalent INTEGER,
        stock_qty_pcs INTEGER NOT NULL,
        cost_price_per_pc REAL NOT NULL,
        is_active INTEGER DEFAULT 1
      )
    ''');

    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        current_debt REAL DEFAULT 0.0
      )
    ''');

    await db.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_date TEXT NOT NULL,
        total_amount REAL NOT NULL,
        payment_method TEXT NOT NULL,
        customer_id INTEGER,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE SET NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        unit_sold TEXT NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    await db.execute('''
      CREATE TABLE debt_ledger (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_id INTEGER NOT NULL,
        date TEXT NOT NULL,
        type TEXT NOT NULL,
        amount REAL NOT NULL,
        sale_id INTEGER,
        FOREIGN KEY (customer_id) REFERENCES customers (id) ON DELETE CASCADE,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE SET NULL
      )
    ''');
  }

  // ==========================================
  // PRODUCTS
  // ==========================================

  Future<int> insertProduct(Product product) async {
    final db = await instance.database;
    return await db.insert('products', product.toMap()..remove('id'));
  }

  Future<List<Product>> getAllProducts() async {
    final db = await instance.database;
    final maps = await db.query(
      'products',
      where: 'is_active = ?',
      whereArgs: [1],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<List<Product>> searchProducts(String query) async {
    final db = await instance.database;
    final maps = await db.query(
      'products',
      where: 'is_active = ? AND name LIKE ?',
      whereArgs: [1, '%$query%'],
      orderBy: 'name ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<int> updateProduct(Product product) async {
    final db = await instance.database;
    return await db.update(
      'products',
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> deleteProduct(int id) async {
    final db = await instance.database;
    return await db.update(
      'products',
      {'is_active': 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Product>> getLowStockProducts({int threshold = 5}) async {
    final db = await instance.database;
    final maps = await db.query(
      'products',
      where: 'is_active = ? AND stock_qty_pcs <= ?',
      whereArgs: [1, threshold],
      orderBy: 'stock_qty_pcs ASC',
    );
    return maps.map((map) => Product.fromMap(map)).toList();
  }

  Future<void> restockProducts(Map<int, int> restockMap) async {
    final db = await instance.database;
    await db.transaction((txn) async {
      for (final entry in restockMap.entries) {
        await txn.rawUpdate(
          'UPDATE products SET stock_qty_pcs = stock_qty_pcs + ? WHERE id = ?',
          [entry.value, entry.key],
        );
      }
    });
  }

  // ==========================================
  // CUSTOMERS
  // ==========================================

  Future<int> insertCustomer(Customer customer) async {
    final db = await instance.database;
    return await db.insert('customers', customer.toMap()..remove('id'));
  }

  Future<List<Customer>> getAllCustomers() async {
    final db = await instance.database;
    final maps = await db.query('customers', orderBy: 'name ASC');
    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  Future<Customer?> getCustomer(int id) async {
    final db = await instance.database;
    final maps = await db.query('customers', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Customer.fromMap(maps.first);
  }

  Future<int> updateCustomer(Customer customer) async {
    final db = await instance.database;
    return await db.update(
      'customers',
      customer.toMap(),
      where: 'id = ?',
      whereArgs: [customer.id],
    );
  }

  // ==========================================
  // SALES
  // ==========================================

  Future<int> insertSale(Sale sale, List<SaleItem> items) async {
    final db = await instance.database;
    return await db.transaction((txn) async {
      final saleId = await txn.insert('sales', sale.toMap()..remove('id'));
      for (final item in items) {
        await txn.insert('sale_items', item.toMap()..remove('id')..['sale_id'] = saleId);
        // Decrement stock
        await txn.rawUpdate(
          'UPDATE products SET stock_qty_pcs = stock_qty_pcs - ? WHERE id = ?',
          [item.quantity, item.productId],
        );
      }
      // If utang, create debt entry
      if (sale.paymentMethod == 'Utang' && sale.customerId != null) {
        await txn.insert('debt_ledger', {
          'customer_id': sale.customerId,
          'date': sale.saleDate,
          'type': 'charge',
          'amount': sale.totalAmount,
          'sale_id': saleId,
        });
        await txn.rawUpdate(
          'UPDATE customers SET current_debt = current_debt + ? WHERE id = ?',
          [sale.totalAmount, sale.customerId],
        );
      }
      return saleId;
    });
  }

  Future<List<Sale>> getSales({String? date, String? paymentMethod}) async {
    final db = await instance.database;
    List<String> conditions = [];
    List<dynamic> args = [];
    if (date != null) {
      conditions.add('sale_date LIKE ?');
      args.add('$date%');
    }
    if (paymentMethod != null) {
      conditions.add('payment_method = ?');
      args.add(paymentMethod);
    }
    final where = conditions.isNotEmpty ? conditions.join(' AND ') : null;
    final maps = await db.query('sales', where: where, whereArgs: args, orderBy: 'sale_date DESC');
    return maps.map((map) => Sale.fromMap(map)).toList();
  }

  Future<List<SaleItem>> getSaleItems(int saleId) async {
    final db = await instance.database;
    final maps = await db.query(
      'sale_items',
      where: 'sale_id = ?',
      whereArgs: [saleId],
    );
    return maps.map((map) => SaleItem.fromMap(map)).toList();
  }

  Future<List<Map<String, dynamic>>> getSaleItemsWithProductNames(int saleId) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT si.*, p.name as product_name
      FROM sale_items si
      LEFT JOIN products p ON si.product_id = p.id
      WHERE si.sale_id = ?
      ORDER BY si.id ASC
    ''', [saleId]);
  }

  Future<Sale?> getSale(int saleId) async {
    final db = await instance.database;
    final maps = await db.query('sales', where: 'id = ?', whereArgs: [saleId]);
    if (maps.isEmpty) return null;
    return Sale.fromMap(maps.first);
  }

  Future<Map<String, dynamic>> getSalesSummary({String? date}) async {
    final db = await instance.database;
    String where = '';
    List<dynamic> args = [];
    if (date != null) {
      where = 'WHERE sale_date LIKE ?';
      args = ['$date%'];
    }
    final result = await db.rawQuery('''
      SELECT
        COALESCE(SUM(total_amount), 0) as total_sales,
        COUNT(*) as total_transactions,
        COALESCE(SUM(CASE WHEN payment_method = 'Cash' THEN total_amount ELSE 0 END), 0) as cash_total,
        COALESCE(SUM(CASE WHEN payment_method = 'GCash' THEN total_amount ELSE 0 END), 0) as gcash_total,
        COALESCE(SUM(CASE WHEN payment_method = 'Utang' THEN total_amount ELSE 0 END), 0) as utang_total
      FROM sales $where
    ''', args);
    return result.first;
  }

  Future<double> getTodaySalesTotal() async {
    final db = await instance.database;
    final now = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      "SELECT COALESCE(SUM(total_amount), 0) as total FROM sales WHERE sale_date LIKE ?",
      ['$now%'],
    );
    return (result.first['total'] as num).toDouble();
  }

  Future<int> getTodayTransactionCount() async {
    final db = await instance.database;
    final now = DateTime.now().toIso8601String().substring(0, 10);
    final result = await db.rawQuery(
      "SELECT COUNT(*) as count FROM sales WHERE sale_date LIKE ?",
      ['$now%'],
    );
    return (result.first['count'] as int);
  }

  // ==========================================
  // DEBT LEDGER
  // ==========================================

  Future<List<Map<String, dynamic>>> getCustomerDebtHistory(int customerId) async {
    final db = await instance.database;
    return await db.rawQuery('''
      SELECT dl.*, s.total_amount as sale_total, s.payment_method
      FROM debt_ledger dl
      LEFT JOIN sales s ON dl.sale_id = s.id
      WHERE dl.customer_id = ?
      ORDER BY dl.date DESC
    ''', [customerId]);
  }

  Future<List<Customer>> getCustomersWithDebt() async {
    final db = await instance.database;
    final maps = await db.query(
      'customers',
      where: 'current_debt > 0',
      orderBy: 'current_debt DESC',
    );
    return maps.map((map) => Customer.fromMap(map)).toList();
  }

  Future<void> recordDebtPayment(int customerId, double amount) async {
    final db = await instance.database;
    final date = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.insert('debt_ledger', {
        'customer_id': customerId,
        'date': date,
        'type': 'payment',
        'amount': amount,
      });
      await txn.rawUpdate(
        'UPDATE customers SET current_debt = current_debt - ? WHERE id = ?',
        [amount, customerId],
      );
    });
  }

  Future close() async {
    final db = _database;
    if (db != null) {
      await db.close();
    }
  }
}
