import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:geolocator/geolocator.dart';
import '../../providers/app_state.dart';

class AddSiteModal extends StatefulWidget {
  const AddSiteModal({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AddSiteModal(),
    );
  }

  @override
  State<AddSiteModal> createState() => _AddSiteModalState();
}

class _AddSiteModalState extends State<AddSiteModal> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _budgetController = TextEditingController(text: '4500000');
  final _latController = TextEditingController(text: '28.4595');
  final _lngController = TextEditingController(text: '77.0266');
  final _targetDateController = TextEditingController(text: '2027-04-30');
  final _areaController = TextEditingController(text: '2500');

  String _selectedType = 'residential';
  String _selectedFloors = 'G+2';
  String _selectedFoundation = 'Isolated Footing (Normal Soil)';
  bool _isFetchingLocation = false;
  bool _isGeneratingPlan = false;

  @override
  void dispose() {
    _nameController.dispose();
    _addressController.dispose();
    _budgetController.dispose();
    _latController.dispose();
    _lngController.dispose();
    _targetDateController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  Future<void> _fetchCurrentLocation() async {
    setState(() => _isFetchingLocation = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 6),
      );

      setState(() {
        _latController.text = position.latitude.toStringAsFixed(6);
        _lngController.text = position.longitude.toStringAsFixed(6);
        if (_addressController.text.isEmpty) {
          _addressController.text = 'Site Coordinates: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}';
        }
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: Color(0xFF2563EB),
            content: Text('📍 Current GPS Location fetched successfully!'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not fetch GPS: $e. You can enter manually.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isFetchingLocation = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isGeneratingPlan = true);

    final state = Provider.of<AppState>(context, listen: false);
    final name = _nameController.text.trim();
    final address = _addressController.text.trim();
    final budget = double.tryParse(_budgetController.text.trim()) ?? 4500000.0;
    final lat = double.tryParse(_latController.text.trim()) ?? 28.4595;
    final lng = double.tryParse(_lngController.text.trim()) ?? 77.0266;
    final targetDate = _targetDateController.text.trim();
    final startDate = DateTime.now().toIso8601String().split('T')[0];
    final areaSqft = double.tryParse(_areaController.text.trim()) ?? 2500.0;

    // Estimated construction quantities
    final cementBags = (areaSqft * 0.42).round();
    final steelKg = (areaSqft * 3.8).round();
    final brickCount = (areaSqft * 18).round();

    await state.createSite(
      name: name,
      type: _selectedType,
      address: address,
      latitude: lat,
      longitude: lng,
      budget: budget,
      startDate: startDate,
      targetDate: targetDate,
    );

    setState(() => _isGeneratingPlan = false);

    if (mounted) {
      Navigator.pop(context);
      _showAiGeneratedPlanDialog(name, areaSqft, budget, cementBags, steelKg, brickCount);
    }
  }

  void _showAiGeneratedPlanDialog(String siteName, double area, double budget, int cement, int steel, int bricks) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: const [
            Icon(Icons.auto_awesome, color: Color(0xFF1E40AF)),
            SizedBox(width: 8),
            Text('AI Project Plan Generated', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '🎉 Site "$siteName" successfully initialized with 9-stage baseline plan!',
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: Color(0xFF1E40AF)),
              ),
              const SizedBox(height: 12),
              const Text('AI Estimated Material Requirements:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(color: Colors.grey.shade50, borderRadius: BorderRadius.circular(8)),
                child: Column(
                  children: [
                    _buildPlanRow('Built-up Area', '${area.toStringAsFixed(0)} sq. ft. ($_selectedFloors)'),
                    _buildPlanRow('Est. Cement', '$cement bags (OPC 53 / PPC)'),
                    _buildPlanRow('Est. TMT Steel', '$steel kg (Fe550 Grade)'),
                    _buildPlanRow('Est. Bricks', '$bricks Class-A units'),
                    _buildPlanRow('Phased Budget', '₹${(budget / 100000).toStringAsFixed(1)} Lakhs allocated'),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text('9 Construction Stages Ready:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
              const SizedBox(height: 4),
              const Text('1. Foundation ➔ 2. Columns ➔ 3. Slab Casting ➔ 4. Brickwork ➔ 5. Plastering ➔ 6. Flooring ➔ 7. Electrical & Plumbing ➔ 8. Painting ➔ 9. Finishing', style: TextStyle(fontSize: 11, color: Colors.grey)),
            ],
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1E40AF), foregroundColor: Colors.white),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Open Project & Start Tracking'),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 11, color: Colors.black54)),
          Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: EdgeInsets.only(
        top: 20,
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Color(0xFFEFF6FF),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.add_business, color: Color(0xFF1E40AF)),
                  ),
                  const SizedBox(width: 12),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Add Construction Project',
                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        'AI Plan & Stage Generation Enabled',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Project Name
              TextFormField(
                controller: _nameController,
                decoration: InputDecoration(
                  labelText: 'Project / Site Name *',
                  hintText: 'e.g. Sunrise Heights or Green Valley Villa',
                  prefixIcon: const Icon(Icons.apartment_rounded),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Please enter project name' : null,
              ),
              const SizedBox(height: 12),

              // Project Type
              DropdownButtonFormField<String>(
                value: _selectedType,
                decoration: InputDecoration(
                  labelText: 'Project Category *',
                  prefixIcon: const Icon(Icons.category_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                items: const [
                  DropdownMenuItem(value: 'residential', child: Text('Residential Building / Villa')),
                  DropdownMenuItem(value: 'commercial', child: Text('Commercial Complex / Office')),
                  DropdownMenuItem(value: 'renovation', child: Text('Renovation & Remodeling')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _selectedType = val);
                },
              ),
              const SizedBox(height: 12),

              // Construction Scope: Built-Up Area & Floors
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _areaController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Area (sq. ft.) *',
                        prefixIcon: const Icon(Icons.square_foot),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty) ? 'Enter sq.ft' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      value: _selectedFloors,
                      decoration: InputDecoration(
                        labelText: 'Floors',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'Ground Floor Only', child: Text('Ground Only')),
                        DropdownMenuItem(value: 'G+1', child: Text('G + 1')),
                        DropdownMenuItem(value: 'G+2', child: Text('G + 2')),
                        DropdownMenuItem(value: 'G+3', child: Text('G + 3')),
                        DropdownMenuItem(value: 'G+4 or High-rise', child: Text('G + 4+')),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _selectedFloors = v);
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Foundation Type
              DropdownButtonFormField<String>(
                value: _selectedFoundation,
                decoration: InputDecoration(
                  labelText: 'Foundation / Soil Type',
                  prefixIcon: const Icon(Icons.terrain),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                items: const [
                  DropdownMenuItem(value: 'Isolated Footing (Normal Soil)', child: Text('Isolated Footing (Normal Soil)')),
                  DropdownMenuItem(value: 'Raft Foundation (Soft Soil)', child: Text('Raft Foundation (Soft Soil)')),
                  DropdownMenuItem(value: 'Deep Piling (High Load)', child: Text('Deep Piling (High Load)')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _selectedFoundation = v);
                },
              ),
              const SizedBox(height: 12),

              // Address
              TextFormField(
                controller: _addressController,
                decoration: InputDecoration(
                  labelText: 'Site Address / Location *',
                  hintText: 'e.g. Sector 48, Sohna Road, Gurugram',
                  prefixIcon: const Icon(Icons.location_on_outlined),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  filled: true,
                  fillColor: Colors.grey.shade50,
                ),
                validator: (val) => (val == null || val.trim().isEmpty) ? 'Please enter address' : null,
              ),
              const SizedBox(height: 12),

              // GPS Auto Fetch Button
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1E40AF),
                  side: const BorderSide(color: Color(0xFF1E40AF)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                onPressed: _isFetchingLocation ? null : _fetchCurrentLocation,
                icon: _isFetchingLocation
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location),
                label: Text(_isFetchingLocation ? 'Fetching GPS Coordinates...' : 'Use Current Device Location (Auto GPS)'),
              ),
              const SizedBox(height: 12),

              // Budget & Target Date
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _budgetController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Budget (₹) *',
                        prefixIcon: const Icon(Icons.currency_rupee),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                      validator: (val) => (val == null || val.trim().isEmpty) ? 'Enter budget' : null,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      controller: _targetDateController,
                      decoration: InputDecoration(
                        labelText: 'Target Date',
                        prefixIcon: const Icon(Icons.calendar_today_outlined),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                        filled: true,
                        fillColor: Colors.grey.shade50,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // Submit Button with AI Generation
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E40AF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  elevation: 2,
                ),
                onPressed: _isGeneratingPlan ? null : _submit,
                icon: _isGeneratingPlan
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.auto_awesome),
                label: Text(
                  _isGeneratingPlan ? 'Generating AI Construction Plan...' : 'Generate AI Plan & Create Project',
                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
