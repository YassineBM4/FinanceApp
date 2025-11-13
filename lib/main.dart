import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'dart:math';

class TransactionModel {
  final String id;
  final String title;
  final double amount;
  final DateTime date;
  final String categoryId;
  final bool isIncome;
  final String currency;
  TransactionModel({
    required this.id,
    required this.title,
    required this.amount,
    required this.date,
    required this.categoryId,
    required this.isIncome,
    this.currency = 'USD',
  });
}

class CategoryModel {
  final String id;
  final String name;
  final IconData icon;
  final Color color;
  CategoryModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
  });
}

class ExchangeService {
  Future<double> getRate(String from, String to) async {
    await Future.delayed(Duration(milliseconds: 300));
    if (from == to) return 1.0;
    return (from.hashCode % 50 + 50) / 100;
  }
}

class TransactionRepository {
  final List<TransactionModel> _items = [];
  List<TransactionModel> getAll() => List.unmodifiable(_items);
  void add(TransactionModel t) => _items.add(t);
  void remove(String id) => _items.removeWhere((e) => e.id == id);
  void clear() => _items.clear();
  void addAll(Iterable<TransactionModel> items) => _items.addAll(items);
}

class FinanceProvider extends ChangeNotifier {
  final TransactionRepository repo;
  final ExchangeService exchange;
  final List<CategoryModel> categories;
  String baseCurrency = 'USD';
  FinanceProvider({required this.repo, required this.exchange, required this.categories}) {
    if (repo.getAll().isEmpty) _seedDemo();
  }

  void _seedDemo() {
    final rnd = Random();
    repo.addAll(List.generate(8, (i) {
      final isIncome = i % 3 == 0;
      return TransactionModel(
        id: 't$i',
        title: isIncome ? 'Salaire' : 'Café',
        amount: double.parse((rnd.nextDouble() * (isIncome ? 1000 : 30) + 5).toStringAsFixed(2)),
        date: DateTime.now().subtract(Duration(days: i * 2)),
        categoryId: categories[i % categories.length].id,
        isIncome: isIncome,
        currency: i % 2 == 0 ? 'USD' : 'EUR',
      );
    }));
  }

  List<TransactionModel> get transactions => repo.getAll();

  double get balance {
    double total = 0;
    for (var t in transactions) {
      total += (t.isIncome ? 1 : -1) * t.amount;
    }
    return double.parse(total.toStringAsFixed(2));
  }

  double totalIncome() => transactions.where((t) => t.isIncome).fold(0.0, (p, n) => p + n.amount);
  double totalExpenses() => transactions.where((t) => !t.isIncome).fold(0.0, (p, n) => p + n.amount);

  Map<String, double> expensesByCategory() {
    final Map<String, double> map = {};
    for (var t in transactions.where((t) => !t.isIncome)) {
      map[t.categoryId] = (map[t.categoryId] ?? 0) + t.amount;
    }
    return map;
  }

  void addTransaction(TransactionModel t) {
    repo.add(t);
    notifyListeners();
  }

  void removeTransaction(String id) {
    repo.remove(id);
    notifyListeners();
  }

  Future<double> convertToBase(String currency, double amount) async {
    final rate = await exchange.getRate(currency, baseCurrency);
    return amount * rate;
  }
}

void main() {
  final categories = [
    CategoryModel(id: 'food', name: 'Food', icon: Icons.fastfood, color: Colors.orange),
    CategoryModel(id: 'transport', name: 'Transport', icon: Icons.directions_car, color: Colors.blue),
    CategoryModel(id: 'salary', name: 'Salary', icon: Icons.attach_money, color: Colors.green),
    CategoryModel(id: 'entertainment', name: 'Entertainment', icon: Icons.movie, color: Colors.purple),
  ];

  runApp(MyApp(categories: categories));
}

class MyApp extends StatelessWidget {
  final List<CategoryModel> categories;
  const MyApp({Key? key, required this.categories}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final repo = TransactionRepository();
    final exchange = ExchangeService();
    return ChangeNotifierProvider(
      create: (_) => FinanceProvider(repo: repo, exchange: exchange, categories: categories),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'Finance Manager',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.lightBlue),
          scaffoldBackgroundColor: Colors.blue.shade50,
          cardColor: Colors.white,
          fontFamily: 'Inter',
        ),
        home: DashboardPage(),
      ),
    );
  }
}

class DashboardPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FinanceProvider>(context);
    final incomes = provider.totalIncome();
    final expenses = provider.totalExpenses();
    final balance = provider.balance;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.lightBlue.shade400,
        foregroundColor: Colors.white,
        title: Text('Gestionnaire de Finances'),
        actions: [
          IconButton(
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => TransactionsPage())),
            icon: Icon(Icons.list),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.lightBlue,
        child: Icon(Icons.add),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AddTransactionPage())),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BankCardPage())),
              child: BalanceCard(balance: balance, income: incomes, expenses: expenses),
            ),
            SizedBox(height: 16),
            Text('Dépenses par catégorie', style: Theme.of(context).textTheme.titleMedium),
            SizedBox(height: 12),
            Expanded(child: CategoryAnalysisWidget()),
          ],
        ),
      ),
    );
  }
}

class BalanceCard extends StatelessWidget {
  final double balance;
  final double income;
  final double expenses;
  const BalanceCard({Key? key, required this.balance, required this.income, required this.expenses}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.lightBlue.shade100,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 6)],
      ),
      padding: EdgeInsets.all(20),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Solde actuel', style: TextStyle(fontSize: 14)),
            SizedBox(height: 6),
            Text('\$${balance.toStringAsFixed(2)}', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Row(children: [
              _smallStat('Revenus', income, Colors.green),
              SizedBox(width: 14),
              _smallStat('Dépenses', expenses, Colors.red),
            ]),
          ]),
          Icon(Icons.account_balance_wallet, size: 60, color: Colors.lightBlue.shade700),
        ],
      ),
    );
  }

  Widget _smallStat(String label, double amt, Color c) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: TextStyle(fontSize: 12, color: c)),
      Text('\$${amt.toStringAsFixed(2)}', style: TextStyle(fontWeight: FontWeight.bold, color: c)),
    ]);
  }
}

// ------------------ Bank Card Page ------------------
class BankCardPage extends StatefulWidget {
  @override
  _BankCardPageState createState() => _BankCardPageState();
}

class _BankCardPageState extends State<BankCardPage> {
  final _formKey = GlobalKey<FormState>();
  String cardNumber = '1234 5678 9012 3456';
  String cardHolder = 'John Doe';
  String expiryDate = '12/26';
  String cvv = '123';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Votre Carte Bancaire'),
        backgroundColor: Colors.lightBlue.shade400,
        foregroundColor: Colors.white,
      ),
      // Keyboard safe scrolling
      body: SingleChildScrollView(
        padding: EdgeInsets.only(left: 16, right: 16, top: 16, bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(
          children: [
            Container(
              height: 200,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(colors: [Colors.lightBlue, Colors.blueAccent]),
                boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 6)],
              ),
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  Text('Your Bank', style: TextStyle(color: Colors.white, fontSize: 18)),
                  Text(cardNumber, style: TextStyle(color: Colors.white, fontSize: 22, letterSpacing: 2)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Card Holder', style: TextStyle(color: Colors.white70, fontSize: 12)),
                      Text('Expires', style: TextStyle(color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(cardHolder, style: TextStyle(color: Colors.white, fontSize: 16)),
                      Text(expiryDate, style: TextStyle(color: Colors.white, fontSize: 16)),
                    ],
                  ),
                ],
              ),
            ),
            SizedBox(height: 20),
            Form(
              key: _formKey,
              child: Column(
                children: [
                  TextFormField(
                    initialValue: cardNumber,
                    decoration: InputDecoration(labelText: 'Numéro de carte'),
                    onSaved: (v) => cardNumber = v ?? cardNumber,
                  ),
                  TextFormField(
                    initialValue: cardHolder,
                    decoration: InputDecoration(labelText: 'Nom du titulaire'),
                    onSaved: (v) => cardHolder = v ?? cardHolder,
                  ),
                  TextFormField(
                    initialValue: expiryDate,
                    decoration: InputDecoration(labelText: 'Date d\'expiration'),
                    onSaved: (v) => expiryDate = v ?? expiryDate,
                  ),
                  TextFormField(
                    initialValue: cvv,
                    decoration: InputDecoration(labelText: 'CVV'),
                    onSaved: (v) => cvv = v ?? cvv,
                  ),
                  SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () {
                      _formKey.currentState?.save();
                      setState(() {});
                      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Informations mises à jour')));
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.lightBlue),
                    child: Text('Mettre à jour', style: TextStyle(color: Colors.white)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ------------------ Transactions Page ------------------
class TransactionsPage extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FinanceProvider>(context);
    final tx = provider.transactions;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.lightBlue.shade400,
        foregroundColor: Colors.white,
        title: Text('Transactions'),
      ),
      body: ListView.builder(
        itemCount: tx.length,
        itemBuilder: (_, i) {
          final t = tx[i];
          final cat = provider.categories.firstWhere((c) => c.id == t.categoryId, orElse: () => provider.categories.first);

          return Container(
            margin: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
            ),
            child: ListTile(
              leading: CircleAvatar(child: Icon(cat.icon)),
              title: Text(t.title),
              subtitle: Text('${t.date.toLocal().toIso8601String().split('T').first} • ${t.currency}'),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (t.isIncome ? '+' : '-') + '\$${t.amount.toStringAsFixed(2)}',
                    style: TextStyle(color: t.isIncome ? Colors.green : Colors.red, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 12),
                  IconButton(
                    onPressed: () => provider.removeTransaction(t.id),
                    icon: Icon(Icons.delete, color: Colors.red),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ------------------ Add Transaction Page ------------------
class AddTransactionPage extends StatefulWidget {
  @override
  _AddTransactionPageState createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final _formKey = GlobalKey<FormState>();
  String title = '';
  double amount = 0;
  bool isIncome = false;
  String categoryId = 'food';

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FinanceProvider>(context);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.lightBlue.shade400,
        foregroundColor: Colors.white,
        title: Text('Ajouter une transaction'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              TextFormField(
                decoration: InputDecoration(labelText: 'Titre'),
                validator: (v) => v == null || v.isEmpty ? 'Entrez un titre' : null,
                onSaved: (v) => title = v ?? '',
              ),
              TextFormField(
                decoration: InputDecoration(labelText: 'Montant'),
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                validator: (v) => v == null || double.tryParse(v) == null ? 'Montant invalide' : null,
                onSaved: (v) => amount = double.parse(v ?? '0'),
              ),
              DropdownButtonFormField<String>(
                value: categoryId,
                items: provider.categories.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                onChanged: (v) => setState(() => categoryId = v ?? categoryId),
                decoration: InputDecoration(labelText: 'Catégorie'),
              ),
              SwitchListTile(
                title: Text('Revenu ?'),
                value: isIncome,
                onChanged: (v) => setState(() => isIncome = v),
              ),
              SizedBox(height: 12),
              ElevatedButton(
                onPressed: () {
                  if (_formKey.currentState?.validate() ?? false) {
                    _formKey.currentState?.save();
                    final tx = TransactionModel(
                      id: DateTime.now().millisecondsSinceEpoch.toString(),
                      title: title,
                      amount: amount,
                      date: DateTime.now(),
                      categoryId: categoryId,
                      isIncome: isIncome,
                      currency: 'USD',
                    );
                    provider.addTransaction(tx);
                    Navigator.pop(context);
                  }
                },
                child: Text('Enregistrer'),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.lightBlue),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ------------------ Category Analysis Widget ------------------
class CategoryAnalysisWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<FinanceProvider>(context);
    final data = provider.expensesByCategory();
    final categories = provider.categories;

    if (data.isEmpty) return Center(child: Text('Aucune dépense pour l\'instant'));
    final total = data.values.fold(0.0, (p, n) => p + n);

    return ListView(
      children: categories.map((c) {
        final amount = data[c.id] ?? 0.0;
        final percent = total == 0 ? 0 : (amount / total) * 100;

        return Container(
          margin: EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
          ),
          child: ListTile(
            leading: CircleAvatar(child: Icon(c.icon), backgroundColor: c.color.withOpacity(0.2)),
            title: Text(c.name),
            subtitle: Text('${percent.toStringAsFixed(1)}% — \$${amount.toStringAsFixed(2)}'),
          ),
        );
      }).toList(),
    );
  }
}
