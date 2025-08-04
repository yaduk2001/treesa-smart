import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:tflite_flutter/tflite_flutter.dart';


class ExpenseTrackerPage extends StatefulWidget {
  const ExpenseTrackerPage({super.key});

  @override
  State<ExpenseTrackerPage> createState() => _ExpenseTrackerPageState();
}

class _ExpenseTrackerPageState extends State<ExpenseTrackerPage> {
  static String MODEL_PATH= 'lib/assets/expense_predictor_model.tflite';
  final _formKey = GlobalKey<FormState>();
  
  // Form Controllers
  final _incomeController = TextEditingController();
  
  // Form Values
  String _selectedFoodPreference = 'Vegetarian';
  String _selectedDiningFrequency = 'Rarely';
  int _smartphoneCount = 0;
  int _fridgeCount = 0;
  int _tvCount = 0;
  bool _hasCar = false;
  bool _hasBike = false;
  bool _hasScooter = false;
  String _travelFrequency = 'Rarely';

  // Dropdown options
  final List<String> _foodPreferences = ['Vegetarian', 'Non-Vegetarian', 'Vegan'];
  final List<String> _frequencies = ['Rarely', 'Sometimes', 'Often', 'Very Often'];

  

  @override
  void dispose() {
    super.dispose();
  }

  Future<double> _predictExpenses(Map<String, dynamic> userData) async {
    try {
      // Base calculation from monthly income
      double baseExpense = userData['monthly_income'] * 0.7;
      
      // Adjust based on dining frequency
      switch (userData['dining_frequency']) {
        case 'Rarely': baseExpense *= 1.0;
        case 'Sometimes': baseExpense *= 1.1;
        case 'Often': baseExpense *= 1.2;
        case 'Very Often': baseExpense *= 1.3;
      }
      
      // Adjust for electronics
      double electronicsCost = (
        userData['smartphone_count'] * 1000 + 
        userData['fridge_count'] * 800 + 
        userData['tv_count'] * 500
      ) / 24; // Spreading cost over 2 years
      
      // Transportation costs
      double transportCost = 0;
      if (userData['has_car']) transportCost += userData['monthly_income'] * 0.15;
      if (userData['has_bike']) transportCost += userData['monthly_income'] * 0.05;
      if (userData['has_scooter']) transportCost += userData['monthly_income'] * 0.03;
      
      // Travel frequency adjustment
      double travelMultiplier = switch (userData['travel_frequency']) {
        'Rarely' => 1.0,
        'Sometimes' => 1.1,
        'Often' => 1.2,
        'Very Often' => 1.3,
        _ => 1.0
      };
      
      return (baseExpense + electronicsCost + transportCost) * travelMultiplier;
    } catch (e) {
      print('Prediction error: $e');
      rethrow;
    }
  }

  void _submitForm() async {
    if (_formKey.currentState!.validate()) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const Center(child: CircularProgressIndicator());
        },
      );

      try {
        final userData = {
          'monthly_income': double.parse(_incomeController.text),
          'food_preference': _selectedFoodPreference,
          'dining_frequency': _selectedDiningFrequency,
          'smartphone_count': _smartphoneCount,
          'fridge_count': _fridgeCount,
          'tv_count': _tvCount,
          'has_car': _hasCar,
          'has_bike': _hasBike,
          'has_scooter': _hasScooter,
          'travel_frequency': _travelFrequency,
        };

        final predictedExpense = await _predictExpenses(userData);
        
        Navigator.pop(context); // Remove loading dialog

        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text(
                'Expense Analysis',
                style: TextStyle(
                  color: Colors.green.shade700,
                  fontWeight: FontWeight.bold,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Predicted Monthly Expenses:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '₹${predictedExpense.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.green.shade700,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildExpenseBreakdown(
                      monthlyIncome: double.parse(_incomeController.text),
                      predictedExpense: predictedExpense,
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Close'),
                ),
              ],
            );
          },
        );
      } catch (e) {
        Navigator.pop(context); // Remove loading dialog
        showDialog(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: const Text('Error'),
              content: Text('Failed to analyze expenses: $e'),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK'),
                ),
              ],
            );
          },
        );
      }
    }
  }

  Widget _buildExpenseBreakdown({
    required double monthlyIncome,
    required double predictedExpense,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBreakdownItem('Basic Expenses', monthlyIncome * 0.3),
          _buildBreakdownItem('Dining & Food', monthlyIncome * 0.2),
          _buildBreakdownItem('Electronics', predictedExpense * 0.15),
          _buildBreakdownItem('Transportation', predictedExpense * 0.25),
          _buildBreakdownItem('Travel & Others', predictedExpense * 0.1),
          const Divider(),
          _buildBreakdownItem('Total', predictedExpense, isTotal: true),
        ],
      ),
    );
  }

  Widget _buildBreakdownItem(String label, double amount, {bool isTotal = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            '₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
              color: isTotal ? Colors.green.shade700 : Colors.black,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCounterField(String label, int value, Function(int) onChanged) {
    return Row(
      children: [
        Text(label),
        const Spacer(),
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: value > 0 ? () => onChanged(value - 1) : null,
        ),
        Text('$value'),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: () => onChanged(value + 1),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Profile'),
        backgroundColor: Colors.green.shade500,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16.0),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Financial Information',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _incomeController,
                      decoration: const InputDecoration(
                        labelText: 'Monthly Income',
                        prefixIcon: Icon(Icons.attach_money),
                        border: OutlineInputBorder(),
                      ),
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your monthly income';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Food Preferences',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedFoodPreference,
                      decoration: const InputDecoration(
                        labelText: 'Food Preference',
                        border: OutlineInputBorder(),
                      ),
                      items: _foodPreferences.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedFoodPreference = value!;
                        });
                      },
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _selectedDiningFrequency,
                      decoration: const InputDecoration(
                        labelText: 'Dining Out Frequency',
                        border: OutlineInputBorder(),
                      ),
                      items: _frequencies.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedDiningFrequency = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Electronics',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildCounterField(
                      'Smartphones',
                      _smartphoneCount,
                      (value) => setState(() => _smartphoneCount = value),
                    ),
                    _buildCounterField(
                      'Refrigerators',
                      _fridgeCount,
                      (value) => setState(() => _fridgeCount = value),
                    ),
                    _buildCounterField(
                      'TVs',
                      _tvCount,
                      (value) => setState(() => _tvCount = value),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Transportation',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    CheckboxListTile(
                      title: const Text('Car'),
                      value: _hasCar,
                      onChanged: (value) {
                        setState(() {
                          _hasCar = value!;
                        });
                      },
                    ),
                    CheckboxListTile(
                      title: const Text('Bike'),
                      value: _hasBike,
                      onChanged: (value) {
                        setState(() {
                          _hasBike = value!;
                        });
                      },
                    ),
                    CheckboxListTile(
                      title: const Text('Scooter'),
                      value: _hasScooter,
                      onChanged: (value) {
                        setState(() {
                          _hasScooter = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Travel Habits',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: _travelFrequency,
                      decoration: const InputDecoration(
                        labelText: 'Travel Frequency',
                        border: OutlineInputBorder(),
                      ),
                      items: _frequencies.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _travelFrequency = value!;
                        });
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitForm,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              child: const Text(
                'Analyze My Expenses',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
} 