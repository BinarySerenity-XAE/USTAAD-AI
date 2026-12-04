import 'package:flutter/material.dart';

import 'google_map_embed_stub.dart'
    if (dart.library.js_interop) 'google_map_embed_web.dart';

class StaticMapPin {
  final String id;
  final String title;
  final String subtitle;
  final double lat;
  final double lng;
  final String badge;

  const StaticMapPin({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.lat,
    required this.lng,
    required this.badge,
  });
}

class LiveMapCard extends StatefulWidget {
  final String heading;
  final String subheading;
  final List<StaticMapPin> pins;

  const LiveMapCard({
    super.key,
    required this.heading,
    required this.subheading,
    required this.pins,
  });

  @override
  State<LiveMapCard> createState() => _LiveMapCardState();
}

class _LiveMapCardState extends State<LiveMapCard> {
  static const _deepGreen = Color(0xFF006B3F);
  int _selectedIdx = 0;

  @override
  Widget build(BuildContext context) {
    final pins = widget.pins;
    final activePin = pins.isNotEmpty
        ? pins[_selectedIdx.clamp(0, pins.length - 1)]
        : const StaticMapPin(
            id: 'default',
            title: 'Lahore, Punjab',
            subtitle: 'Gulberg III',
            lat: 31.5204,
            lng: 74.3587,
            badge: 'LIVE',
          );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF86EFAC)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.map_outlined, color: _deepGreen, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.heading,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _deepGreen,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      widget.subheading,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF475569)),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFDCFCE7),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '${pins.length} Pins',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: _deepGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          // Live Google Map iframe (static pin focus — zero real-time GPS lag)
          KeyedSubtree(
            key: ValueKey('${activePin.lat}_${activePin.lng}_${activePin.id}'),
            child: buildGoogleMapEmbed(
              lat: activePin.lat,
              lng: activePin.lng,
              label: activePin.title,
            ),
          ),
          if (pins.isNotEmpty) ...[
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(pins.length, (i) {
                  final p = pins[i];
                  final selected = i == _selectedIdx;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => setState(() => _selectedIdx = i),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: selected ? _deepGreen : const Color(0xFFF0FDF4),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected ? _deepGreen : const Color(0xFFBBF7D0),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.location_on,
                              size: 16,
                              color: selected ? const Color(0xFFBBF7D0) : _deepGreen,
                            ),
                            const SizedBox(width: 6),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.title,
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    color: selected ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                ),
                                Text(
                                  '${p.subtitle} • ${p.badge}',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: selected ? const Color(0xFFDCFCE7) : const Color(0xFF166534),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
