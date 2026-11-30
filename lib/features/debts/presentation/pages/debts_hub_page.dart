
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class DebtsHubPage extends StatelessWidget {
  const DebtsHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Долги')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: ListTile(
              leading: const Icon(Icons.people_alt_rounded),
              title: const Text('Долги клиентов', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Кто должен магазину'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/debts/customers'),
            ),
          ),
          const SizedBox(height: 10),
          Card(
            child: ListTile(
              leading: const Icon(Icons.apartment_rounded),
              title: const Text('Долги фирмам', style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('Кому должен магазин'),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => context.push('/debts/suppliers'),
            ),
          ),
        ],
      ),
    );
  }
}

