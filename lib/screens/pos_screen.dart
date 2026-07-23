import 'package:flutter/material.dart';
import '../Database/db.dart';
import '../helpers/formatter.dart';
import '../models/product.dart';
import '../models/customer.dart';
import '../models/sale.dart';
import '../models/sale_item.dart';
import '../widgets/product_card.dart';
import '../widgets/cart_item_tile.dart';

class PosScreen extends StatefulWidget {
  const PosScreen({super.key});

  @override
  State<PosScreen> createState() => _PosScreenState();
}

class CartItem {
  final Product product;
  int quantity;
  bool isWholesale;

  CartItem({required this.product, this.quantity = 1, this.isWholesale = false});

  double get unitPrice => isWholesale && product.wholesalePrice != null
      ? product.wholesalePrice!
      : product.retailPrice;

  double get subtotal => unitPrice * quantity;

  String get unit => isWholesale ? 'wholesale' : 'piece';
}

class _PosScreenState extends State<PosScreen> {
  List<Product> _products = [];
  final List<CartItem> _cart = [];
  String _searchQuery = '';
  Customer? _selectedCustomer;
  List<Customer> _customers = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProducts();
    _loadCustomers();
  }

  Future<void> _loadProducts() async {
    final products = await DatabaseHelper.instance.getAllProducts();
    setState(() {
      _products = products;
      _isLoading = false;
    });
  }

  Future<void> _loadCustomers() async {
    final customers = await DatabaseHelper.instance.getAllCustomers();
    setState(() => _customers = customers);
  }

  void _addToCart(Product product) {
    setState(() {
      final existing = _cart.where((c) => c.product.id == product.id).toList();
      if (existing.isNotEmpty) {
        existing.first.quantity++;
      } else {
        _cart.add(CartItem(product: product));
      }
    });
    if (mounted) {
      final qty = _cart.firstWhere((c) => c.product.id == product.id).quantity;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${product.name} x$qty'),
          duration: const Duration(milliseconds: 600),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        ),
      );
    }
  }

  void _removeFromCart(int index) {
    setState(() => _cart.removeAt(index));
  }

  void _updateQuantity(int index, int qty) {
    setState(() => _cart[index].quantity = qty);
  }

  void _toggleUnit(int index) {
    setState(() {
      final item = _cart[index];
      if (item.product.wholesalePrice != null) {
        item.isWholesale = !item.isWholesale;
      }
    });
  }

  double get _total => _cart.fold(0, (sum, item) => sum + item.subtotal);

  Future<void> _processSale(String method) async {
    if (_cart.isEmpty) return;

    if (method == 'Utang' && _selectedCustomer == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a customer for utang.')),
      );
      return;
    }

    // Check stock
    for (final item in _cart) {
      if (item.quantity > item.product.stockQtyPcs) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Insufficient stock for ${item.product.name}')),
        );
        return;
      }
    }

    final sale = Sale(
      saleDate: DateTime.now().toIso8601String(),
      totalAmount: _total,
      paymentMethod: method,
      customerId: _selectedCustomer?.id,
    );

    final items = _cart
        .map((c) => SaleItem(
              saleId: 0,
              productId: c.product.id!,
              quantity: c.quantity,
              unitSold: c.unit,
              subtotal: c.subtotal,
            ))
        .toList();

    await DatabaseHelper.instance.insertSale(sale, items);

    setState(() {
      _cart.clear();
      _selectedCustomer = null;
    });

    await _loadProducts();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sale completed!'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  void _showPaymentDialog() {
    if (_cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cart is empty')),
      );
      return;
    }

    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                formatPeso(_total),
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                '${_cart.fold(0, (sum, c) => sum + c.quantity)} items',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _showCashPayment();
                      },
                      icon: const Icon(Icons.money),
                      label: const Text('Cash'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Navigator.pop(context);
                        _processSale('GCash');
                      },
                      icon: const Icon(Icons.phone_android),
                      label: const Text('GCash'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showUtangCustomerPicker();
                  },
                  icon: const Icon(Icons.person_add, size: 22),
                  label: const Text(
                    'Charge to Utang',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showUtangCustomerPicker() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Select Customer',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                'Total: ${formatPeso(_total)}',
                style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (_customers.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'No customers yet. Add one from the Customers screen first.',
                    textAlign: TextAlign.center,
                  ),
                )
              else
                SizedBox(
                  height: 250,
                  child: ListView.builder(
                    itemCount: _customers.length,
                    itemBuilder: (context, index) {
                      final customer = _customers[index];
                      final hasDebt = customer.currentDebt > 0;
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: hasDebt ? Colors.red.shade100 : Colors.green.shade100,
                            child: Text(
                              customer.name[0].toUpperCase(),
                              style: TextStyle(
                                color: hasDebt ? Colors.red.shade700 : Colors.green.shade700,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: hasDebt
                              ? Text('Utang: ${formatPeso(customer.currentDebt)}',
                                  style: TextStyle(color: Colors.red.shade600, fontSize: 12))
                              : null,
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () {
                            Navigator.pop(context);
                            _selectedCustomer = customer;
                            _processSale('Utang');
                          },
                        ),
                      );
                    },
                  ),
                ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCashPayment() {
    final amountController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Cash Payment'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Total: ${formatPeso(_total)}',
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Amount Received',
                  prefixText: '₱ ',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final amount = double.tryParse(amountController.text) ?? 0;
                if (amount < _total) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Insufficient amount')),
                  );
                  return;
                }
                Navigator.pop(context);
                _processSale('Cash');
                _showChangeDialog(amount - _total);
              },
              child: const Text('Confirm'),
            ),
          ],
        );
      },
    );
  }

  void _showChangeDialog(double change) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Change'),
        content: Text(
          formatPeso(change),
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 800;
    final filteredProducts = _searchQuery.isEmpty
        ? _products
        : _products.where((p) => p.name.toLowerCase().contains(_searchQuery.toLowerCase())).toList();

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
          child: AppBar(
            title: const Text(
              'POS',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            centerTitle: false,
            elevation: 0,
            backgroundColor: const Color(0xFFE68A00),
            actions: [
              IconButton(
                onPressed: () => Navigator.pushReplacementNamed(context, '/'),
                icon: const Icon(Icons.home),
              ),
            ],
          ),
        ),
      ),
      body: isWide ? _buildWideLayout(filteredProducts) : _buildNarrowLayout(filteredProducts),
      floatingActionButton: _cart.isNotEmpty
          ? FloatingActionButton.extended(
              onPressed: _showPaymentDialog,
              icon: const Icon(Icons.shopping_cart_checkout),
              label: Text('Pay ${formatPeso(_total)}'),
            )
          : null,
    );
  }

  Widget _buildWideLayout(List<Product> filteredProducts) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  onChanged: (v) => setState(() => _searchQuery = v),
                  decoration: InputDecoration(
                    hintText: 'Search products...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            onPressed: () => setState(() => _searchQuery = ''),
                            icon: const Icon(Icons.clear),
                          )
                        : null,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
              ),
              Expanded(
                child: _isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : filteredProducts.isEmpty
                        ? const Center(child: Text('No products found'))
                        : GridView.builder(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: 4,
                              childAspectRatio: 0.8,
                              crossAxisSpacing: 8,
                              mainAxisSpacing: 8,
                            ),
                            itemCount: filteredProducts.length,
                            itemBuilder: (context, index) {
                              final product = filteredProducts[index];
                              final qty = _cart
                                  .where((c) => c.product.id == product.id)
                                  .fold(0, (sum, c) => sum + c.quantity);
                              return ProductCard(
                                product: product,
                                onTap: () => _addToCart(product),
                                cartQuantity: qty,
                              );
                            },
                          ),
              ),
            ],
          ),
        ),
        Container(
          width: 380,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(left: BorderSide(color: Colors.grey.shade300)),
          ),
          child: _buildCartPanel(),
        ),
      ],
    );
  }

  Widget _buildNarrowLayout(List<Product> filteredProducts) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: TextField(
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: 'Search products...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      onPressed: () => setState(() => _searchQuery = ''),
                      icon: const Icon(Icons.clear),
                    )
                  : null,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              contentPadding: const EdgeInsets.symmetric(horizontal: 16),
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredProducts.isEmpty
                  ? const Center(child: Text('No products found'))
                    : GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: (MediaQuery.of(context).size.width / 180).floor(),
                        childAspectRatio: 0.8,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: filteredProducts.length,
                      itemBuilder: (context, index) {
                        final product = filteredProducts[index];
                        final qty = _cart
                            .where((c) => c.product.id == product.id)
                            .fold(0, (sum, c) => sum + c.quantity);
                        return ProductCard(
                          product: product,
                          onTap: () => _addToCart(product),
                          cartQuantity: qty,
                        );
                      },
                    ),
        ),
        Container(
          height: 250,
          decoration: BoxDecoration(
            color: Colors.grey.shade50,
            border: Border(top: BorderSide(color: Colors.grey.shade300)),
          ),
          child: _buildCartPanel(isCompact: true),
        ),
      ],
    );
  }

  Widget _buildCartPanel({bool isCompact = false}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              const Icon(Icons.shopping_cart, size: 20),
              const SizedBox(width: 8),
              Text(
                'Cart (${_cart.fold(0, (sum, c) => sum + c.quantity)} items)',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              if (_cart.isNotEmpty)
                TextButton.icon(
                  onPressed: () => setState(() => _cart.clear()),
                  icon: const Icon(Icons.delete_outline, size: 16),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(foregroundColor: Colors.red),
                ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: _cart.isEmpty
              ? const Center(child: Text('Tap a product to add'))
              : ListView.separated(
                  itemCount: _cart.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, index) {
                    final item = _cart[index];
                    return CartItemTile(
                      productName: item.product.name,
                      quantity: item.quantity,
                      unit: item.unit,
                      unitPrice: item.unitPrice,
                      subtotal: item.subtotal,
                      onQuantityChanged: (qty) => _updateQuantity(index, qty),
                      onRemove: () => _removeFromCart(index),
                      canToggleUnit: item.product.wholesalePrice != null,
                      isWholesale: item.isWholesale,
                      onToggleUnit: () => _toggleUnit(index),
                    );
                  },
                ),
        ),
        if (_cart.isNotEmpty)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Colors.grey.shade300)),
            ),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total:', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(
                      formatPeso(_total),
                      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _showPaymentDialog,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Theme.of(context).colorScheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                    child: const Text('Proceed to Payment', style: TextStyle(fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
