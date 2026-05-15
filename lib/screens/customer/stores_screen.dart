import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/store_service.dart';
import '../../models/store_model.dart';
import '../../widgets/store_card.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/empty_state_widget.dart';
import '../../widgets/error_state_widget.dart';
import 'store_details_screen.dart';

class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});

  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Stores'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search stores by name or location...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
              ),
              onChanged: (val) => setState(() => _searchQuery = val.toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<StoreModel>>(
              future: context.read<StoreService>().getApprovedStores(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const LoadingWidget(message: 'Loading stores...');
                }
                if (snapshot.hasError) {
                  return const ErrorStateWidget(errorMessage: 'Failed to load stores.');
                }

                final allStores = snapshot.data ?? [];

                final filteredStores = allStores.where((s) {
                  if (_searchQuery.isEmpty) return true;
                  return s.storeName.toLowerCase().contains(_searchQuery) ||
                         s.location.toLowerCase().contains(_searchQuery);
                }).toList();

                if (filteredStores.isEmpty) {
                  return const EmptyStateWidget(
                    imageAsset: 'assets/images/empty_stores.png',
                    title: 'No stores available.',
                    subtitle: 'Try searching something else.',
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  itemCount: filteredStores.length,
                  itemBuilder: (context, index) {
                    final store = filteredStores[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: StoreCard(
                        storeName: store.storeName,
                        imageUrl: store.logoUrl,
                        location: store.location,
                        rating: store.rating,
                        totalProducts: store.totalProducts,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => StoreDetailsScreen(storeId: store.storeId),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
