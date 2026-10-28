import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/app_state.dart';
import '../../services/geofence_service.dart';

class SiteManagementScreen extends StatefulWidget {
  const SiteManagementScreen({super.key});

  @override
  State<SiteManagementScreen> createState() => _SiteManagementScreenState();
}

class _SiteManagementScreenState extends State<SiteManagementScreen> {
  // New site form controllers
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _budgetController = TextEditingController();
  final _latController = TextEditingController(text: '28.4595');
  final _lonController = TextEditingController(text: '77.0266');
  String _selectedType = 'residential';

  // Subcontractor form controllers
  final _subNameController = TextEditingController();
  final _subTradeController = TextEditingController();
  final _subPhoneController = TextEditingController();
  final _subAmountController = TextEditingController();

  // Drawing controller
  final _drawingNameController = TextEditingController();

  bool _isAutoFetchingGps = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _budgetController.dispose();
    _latController.dispose();
    _lonController.dispose();
    _subNameController.dispose();
    _subTradeController.dispose();
    _subPhoneController.dispose();
    _subAmountController.dispose();
    _drawingNameController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentGps() async {
    setState(() => _isAutoFetchingGps = true);
    final pos = await GeofenceService.instance.getCurrentPosition();
    setState(() => _isAutoFetchingGps = false);
    if (pos != null) {
      _latController.text = pos['latitude']!.toStringAsFixed(4);
      _lonController.text = pos['longitude']!.toStringAsFixed(4);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('📍 GPS coordinates auto-detected from device')),
      );
    }
  }

  void _showCreateSiteDialog(AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Create New Construction Site'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _nameController,
                decoration: const InputDecoration(labelText: 'Site Name (e.g. Royal Heights)'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: const InputDecoration(labelText: 'Project Type'),
                items: const [
                  DropdownMenuItem(value: 'residential', child: Text('Residential')),
                  DropdownMenuItem(value: 'commercial', child: Text('Commercial')),
                  DropdownMenuItem(value: 'renovation', child: Text('Renovation')),
                ],
                onChanged: (val) => setState(() => _selectedType = val ?? 'residential'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(labelText: 'Site Address'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _budgetController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Total Budget (₹)'),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _latController,
                      decoration: const InputDecoration(labelText: 'Latitude'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: _lonController,
                      decoration: const InputDecoration(labelText: 'Longitude'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              TextButton.icon(
                onPressed: _fetchCurrentGps,
                icon: _isAutoFetchingGps
                    ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
                label: const Text('Auto-fetch GPS Coordinates'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
            onPressed: () {
              if (_nameController.text.trim().isEmpty) return;
              state.createSite(
                name: _nameController.text.trim(),
                type: _selectedType,
                address: _addressController.text.trim().isNotEmpty ? _addressController.text.trim() : 'Site Location',
                latitude: double.tryParse(_latController.text) ?? 28.4595,
                longitude: double.tryParse(_lonController.text) ?? 77.0266,
                budget: double.tryParse(_budgetController.text) ?? 2500000,
                startDate: DateTime.now().toIso8601String().split('T')[0],
                targetDate: '2026-12-31',
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Site created successfully!')),
              );
            },
            child: const Text('Create Site'),
          ),
        ],
      ),
    );
  }

  void _showAddSubcontractorDialog(AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Subcontractor'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _subNameController, decoration: const InputDecoration(labelText: 'Name / Contractor')),
            TextField(controller: _subTradeController, decoration: const InputDecoration(labelText: 'Trade (e.g. Tile Work)')),
            TextField(controller: _subPhoneController, decoration: const InputDecoration(labelText: 'Phone (+91)')),
            TextField(controller: _subAmountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Contract Amount (₹)')),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
            onPressed: () {
              if (_subNameController.text.trim().isEmpty) return;
              state.addSubcontractor(
                name: _subNameController.text.trim(),
                trade: _subTradeController.text.trim().isNotEmpty ? _subTradeController.text.trim() : 'Specialist',
                phone: _subPhoneController.text.trim().isNotEmpty ? _subPhoneController.text.trim() : '+919999999999',
                contractAmount: double.tryParse(_subAmountController.text) ?? 100000,
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Subcontractor added to site')),
              );
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
  }

  void _showUploadDrawingDialog(AppState state) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Upload Drawing (Photo/PDF)'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: _drawingNameController, decoration: const InputDecoration(labelText: 'Drawing Name (e.g. Electrical Layout)')),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: const [
                  Icon(Icons.auto_awesome, color: Color(0xFF1E40AF), size: 20),
                  SizedBox(width: 8),
                  Expanded(child: Text('Version auto-incremented (e.g. v2, v3)', style: TextStyle(fontSize: 12))),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
            onPressed: () {
              if (_drawingNameController.text.trim().isEmpty) return;
              state.uploadDrawing(
                name: _drawingNameController.text.trim(),
                fileUrl: 'https://images.unsplash.com/photo-1503387762-592deb58ef4e?auto=format&fit=crop&w=800&q=80',
              );
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Drawing uploaded and versioned')),
              );
            },
            child: const Text('Upload & Version'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = Provider.of<AppState>(context);
    final currentSite = state.currentSite;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Site Management'),
        backgroundColor: const Color(0xFF1E40AF),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Create Site Button
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF1E40AF),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () => _showCreateSiteDialog(state),
            icon: const Icon(Icons.add_business),
            label: const Text('Create New Site (GPS Auto-Fetch)', style: TextStyle(fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),

          // Current Site Card
          if (currentSite != null) ...[
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(currentSite.name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(currentSite.address, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text('Geofence Radius: ${currentSite.geofenceRadius}m', style: const TextStyle(fontSize: 12)),
                        const Spacer(),
                        Text('GPS: ${currentSite.latitude}, ${currentSite.longitude}', style: const TextStyle(fontSize: 12, color: Colors.blue)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Site Drawings Section
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Architectural Drawings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.upload_file, color: Color(0xFF1E40AF)),
                          onPressed: () => _showUploadDrawingDialog(state),
                          tooltip: 'Upload Drawing',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (state.drawings.isEmpty)
                      const Text('No drawings uploaded yet', style: TextStyle(color: Colors.grey))
                    else
                      ...state.drawings.map((d) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              padding: const EdgeInsets.all(6),
                              decoration: BoxDecoration(color: Colors.blue.shade50, borderRadius: BorderRadius.circular(6)),
                              child: const Icon(Icons.architecture, color: Color(0xFF1E40AF)),
                            ),
                            title: Text(d.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text('Version ${d.version} • Uploaded'),
                            trailing: TextButton(
                              onPressed: () {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Opening ${d.name} (${d.version})')),
                                );
                              },
                              child: const Text('View'),
                            ),
                          )),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Subcontractors Section
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subcontractors', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        IconButton(
                          icon: const Icon(Icons.person_add, color: Color(0xFF1E40AF)),
                          onPressed: () => _showAddSubcontractorDialog(state),
                          tooltip: 'Add Subcontractor',
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (state.subcontractors.isEmpty)
                      const Text('No subcontractors added yet', style: TextStyle(color: Colors.grey))
                    else
                      ...state.subcontractors.map((s) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const CircleAvatar(backgroundColor: Color(0xFFEFF6FF), child: Icon(Icons.build, size: 16, color: Color(0xFF1E40AF))),
                            title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
                            subtitle: Text('${s.trade} • ${s.phone}'),
                            trailing: Text('₹${s.contractAmount.toStringAsFixed(0)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                          )),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
