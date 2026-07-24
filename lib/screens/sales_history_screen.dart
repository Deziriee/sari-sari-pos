import 'package:flutter/material.dart';
import '../Database/db.dart';
import '../helpers/formatter.dart';
import '../models/sale.dart';

class SalesHistoryScreen extends StatefulWidget {
  const SalesHistoryScreen({super.key});

  @override
  State<SalesHistoryScreen> createState() => _SalesHistoryScreenState();
}

class _SalesHistoryScreenState extends State<SalesHistoryScreen> {
  List<Sale> _sales = [];
  Map<String, dynamic> _summary = {};
  bool _isLoading = true;
  DateTime _selectedDate = DateTime.now();
  bool _filterByDate = false;
  String? _filterByMethod;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  Future<void> _loadSales() async {
    final sales = await DatabaseHelper.instance.getSales(
      date: _filterByDate ? _selectedDate.toIso8601String().substring(0, 10) : null,
      paymentMethod: _filterByMethod,
    );
    final summary = await DatabaseHelper.instance.getSalesSummary(
      date: _filterByDate ? _selectedDate.toIso8601String().substring(0, 10) : null,
    );
    setState(() {
      _sales = sales;
      _summary = summary;
      _isLoading = false;
    });
  }

  void _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
      _loadSales();
    }
  }

  void _showSaleDetails(Sale sale) async {
    final items = await DatabaseHelper.instance.getSaleItemsWithProductNames(sale.id!);
    if (!mounted) return;

    final saleDate = DateTime.tryParse(sale.saleDate);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          expand: false,
          builder: (context, scrollController) {
            return Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        'Receipt',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        saleDate != null ? formatDateTime(saleDate) : '',
                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                        decoration: BoxDecoration(
                          color: _getMethodColor(sale.paymentMethod).withAlpha(25),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          sale.paymentMethod,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: _getMethodColor(sale.paymentMethod),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    controller: scrollController,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: items.length,
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final name = item['product_name'] as String? ?? 'Unknown';
                      final qty = item['quantity'] as int;
                      final unit = item['unit_sold'] as String;
                      final subtotal = (item['subtotal'] as num).toDouble();
                      final unitPrice = qty > 0 ? subtotal / qty : 0.0;

                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    name,
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${formatPeso(unitPrice)} x $qty ($unit)',
                                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatPeso(subtotal),
                              style: const TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade50,
                    border: Border(top: BorderSide(color: Colors.grey.shade200)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        formatPeso(sale.totalAmount),
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Color _getMethodColor(String method) {
    switch (method) {
      case 'Cash':
        return Colors.green;
      case 'GCash':
        return Colors.blue;
      case 'Utang':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getMethodIcon(String method) {
    switch (method) {
      case 'Cash':
        return Icons.money;
      case 'GCash':
        return Icons.phone_android;
      case 'Utang':
        return Icons.receipt_long;
      default:
        return Icons.payment;
    }
  }

  Widget _buildMethodFilter(String label, String? method) {
    final isSelected = _filterByMethod == method;
    final color = method != null ? _getMethodColor(method) : Colors.grey;
    return FilterChip(
      label: Text(label),
      selected: isSelected,
      onSelected: (selected) {
        setState(() => _filterByMethod = selected ? method : null);
        _loadSales();
      },
      avatar: method != null
          ? Icon(_getMethodIcon(method), size: 16, color: isSelected ? Colors.white : color)
          : Icon(Icons.all_inclusive, size: 16, color: isSelected ? Colors.white : Colors.grey),
      selectedColor: color,
      checkmarkColor: Colors.white,
      labelStyle: TextStyle(
        color: isSelected ? Colors.white : Colors.black87,
        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: ClipRRect(
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(20)),
          child: AppBar(
            title: const Text(
              'Sales History',
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: Colors.white,
              ),
            ),
            centerTitle: false,
            elevation: 0,
            backgroundColor: const Color(0xFFE68A00),

          ),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.grey.shade50,
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryChip(
                              label: 'Total',
                              value: formatPeso((_summary['total_sales'] as num?)?.toDouble() ?? 0),
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryChip(
                              label: 'Transactions',
                              value: '${_summary['total_transactions'] ?? 0}',
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _SummaryChip(
                              label: 'Cash',
                              value: formatPeso((_summary['cash_total'] as num?)?.toDouble() ?? 0),
                              color: Colors.green,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryChip(
                              label: 'GCash',
                              value: formatPeso((_summary['gcash_total'] as num?)?.toDouble() ?? 0),
                              color: Colors.blue,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _SummaryChip(
                              label: 'Utang',
                              value: formatPeso((_summary['utang_total'] as num?)?.toDouble() ?? 0),
                              color: Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          FilterChip(
                            label: Text(_filterByDate
                                ? formatDate(_selectedDate)
                                : 'All Time'),
                            selected: _filterByDate,
                            onSelected: (selected) {
                              setState(() => _filterByDate = selected);
                              _loadSales();
                            },
                            avatar: Icon(
                              _filterByDate ? Icons.calendar_today : Icons.all_inclusive,
                              size: 18,
                            ),
                          ),
                          if (_filterByDate) ...[
                            const SizedBox(width: 8),
                            TextButton.icon(
                              onPressed: _pickDate,
                              icon: const Icon(Icons.edit_calendar, size: 18),
                              label: const Text('Change Date'),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            '${_sales.length} sales',
                            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 36,
                        child: ListView(
                          scrollDirection: Axis.horizontal,
                          children: [
                            _buildMethodFilter('All', null),
                            const SizedBox(width: 8),
                            _buildMethodFilter('Cash', 'Cash'),
                            const SizedBox(width: 8),
                            _buildMethodFilter('GCash', 'GCash'),
                            const SizedBox(width: 8),
                            _buildMethodFilter('Utang', 'Utang'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: _sales.isEmpty
                      ? const Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.receipt_long, size: 64, color: Colors.grey),
                              SizedBox(height: 12),
                              Text('No sales recorded', style: TextStyle(color: Colors.grey)),
                            ],
                          ),
                        )
                      : RefreshIndicator(
                          onRefresh: _loadSales,
                          child: ListView.separated(
                            itemCount: _sales.length,
                            separatorBuilder: (_, _) => const Divider(height: 1),
                            itemBuilder: (context, index) {
                              final sale = _sales[index];
                              final date = DateTime.tryParse(sale.saleDate);
                              final methodColor = _getMethodColor(sale.paymentMethod);

                              return ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: methodColor.withAlpha(25),
                                  child: Icon(_getMethodIcon(sale.paymentMethod), color: methodColor, size: 20),
                                ),
                                title: Text(
                                  formatPeso(sale.totalAmount),
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                ),
                                subtitle: Row(
                                  children: [
                                    Text(
                                      sale.paymentMethod,
                                      style: TextStyle(fontSize: 12, color: methodColor),
                                    ),
                                    if (date != null) ...[
                                      Text(
                                        ' • ${formatDate(date)} ${formatTime(date)}',
                                        style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                                      ),
                                    ],
                                  ],
                                ),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () => _showSaleDetails(sale),
                              );
                            },
                          ),
                        ),
                ),
              ],
            ),
    );
  }
}

class _SummaryChip extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _SummaryChip({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withAlpha(15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
