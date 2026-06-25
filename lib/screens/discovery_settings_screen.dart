import 'package:flutter/material.dart';

class DiscoverySettingsScreen extends StatefulWidget {
  const DiscoverySettingsScreen({super.key});

  @override
  State<DiscoverySettingsScreen> createState() => _DiscoverySettingsScreenState();
}

class _DiscoverySettingsScreenState extends State<DiscoverySettingsScreen> {
  RangeValues _ageRange = const RangeValues(18, 99);
  double _distance = 100;
  String _selectedGender = 'Everyone';
  bool _showMeOnTinder = true;

  final List<String> _genderOptions = ['Men', 'Women', 'Everyone'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Discovery Settings'),
        backgroundColor: Colors.deepPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- Age Range ---
          const Text(
            'Age Range',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${_ageRange.start.round()}'),
              Expanded(
                child: RangeSlider(
                  values: _ageRange,
                  min: 18,
                  max: 99,
                  divisions: 81,
                  labels: RangeLabels(
                    '${_ageRange.start.round()}',
                    '${_ageRange.end.round()}',
                  ),
                  onChanged: (values) {
                    setState(() => _ageRange = values);
                  },
                  activeColor: Colors.deepPurple,
                ),
              ),
              Text('${_ageRange.end.round()}'),
            ],
          ),
          const Divider(height: 32),

          // --- Distance ---
          const Text(
            'Max Distance',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('${_distance.round()} km'),
              Expanded(
                child: Slider(
                  value: _distance,
                  min: 10,
                  max: 300,
                  divisions: 29,
                  onChanged: (value) {
                    setState(() => _distance = value);
                  },
                  activeColor: Colors.deepPurple,
                ),
              ),
              const Text('300 km'),
            ],
          ),
          const Divider(height: 32),

          // --- Gender ---
          const Text(
            'Show Me',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: _genderOptions.map((gender) {
              final isSelected = _selectedGender == gender;
              return ChoiceChip(
                label: Text(gender),
                selected: isSelected,
                onSelected: (selected) {
                  if (selected) setState(() => _selectedGender = gender);
                },
                selectedColor: Colors.deepPurple,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                ),
              );
            }).toList(),
          ),
          const Divider(height: 32),

          // --- Show Me on Tinder (Toggle) ---
          SwitchListTile(
            title: const Text('Show me on ORBIT\'S CHAT'),
            subtitle: const Text('Appear in other users\' feeds'),
            value: _showMeOnTinder,
            onChanged: (value) {
              setState(() => _showMeOnTinder = value);
            },
            activeColor: Colors.deepPurple,
          ),
          const Divider(height: 32),

          // --- Save Button ---
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: () {
                // Save settings and close
                // You can add API call here later
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Settings saved')),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Save & Apply',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ),
          ),
        ],
      ),
    );
  }
}