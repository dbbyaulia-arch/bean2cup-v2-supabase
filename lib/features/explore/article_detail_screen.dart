import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';

class ArticleDetailScreen extends StatelessWidget {
  final String title;
  final String content;
  final String icon;
  final String? coordinates;
  final String? altitude;
  final String? terroir;

  const ArticleDetailScreen({
    super.key,
    required this.title,
    required this.content,
    required this.icon,
    this.coordinates,
    this.altitude,
    this.terroir,
  });

  Widget _buildDigitalOriginMap(String targetRegion, String coords, String alt, String terr) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 16),
      height: 200,
      width: double.infinity,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withAlpha((0.8 * 255).toInt()), width: 1.5),
        boxShadow: [
          BoxShadow(color: colorDarkBrown.withAlpha((0.1 * 255).toInt()), blurRadius: 15, offset: const Offset(0, 5))
        ],
        image: const DecorationImage(
          image: NetworkImage('https://images.unsplash.com/photo-1524661135-423995f22d0b?w=600'),
          fit: BoxFit.cover,
          opacity: 0.25,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 5, mainAxisSpacing: 1, crossAxisSpacing: 1),
              itemCount: 20,
              itemBuilder: (c, i) => Container(decoration: BoxDecoration(border: Border.all(color: Colors.white.withAlpha((0.15 * 255).toInt()), width: 0.5))),
            ),
          ),
          Positioned(
            top: 12,
            right: 12,
            child: Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: Colors.white.withAlpha((0.4 * 255).toInt()), shape: BoxShape.circle),
              child: const Icon(Icons.explore_rounded, color: colorDarkBrown, size: 20),
            ),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(shape: BoxShape.circle, color: colorSoftPeach.withAlpha((0.4 * 255).toInt())),
                    ),
                    const Icon(Icons.location_on_rounded, size: 36, color: Colors.redAccent),
                  ],
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: colorDarkBrown, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    targetRegion.replaceAll('Kopi ', ''),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                  ),
                )
              ],
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: colorDarkBrown.withAlpha((0.9 * 255).toInt()),
                borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.layers_outlined, color: colorLightPeach, size: 24),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Koordinat: $coords', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold, fontFamily: 'monospace')),
                        const SizedBox(height: 2),
                        Text('Ketinggian: $alt  |  Terroir: $terr', style: const TextStyle(color: colorLightPeach, fontSize: 10, overflow: TextOverflow.ellipsis), maxLines: 1),
                      ],
                    ),
                  )
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Detail Artikel', style: TextStyle(color: colorDarkBrown)),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: buildGlassCard(
            padding: const EdgeInsets.all(24),
            radius: 28,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha((0.4 * 255).toInt()),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withAlpha((0.6 * 255).toInt())),
                    ),
                    child: Text(icon, style: const TextStyle(fontSize: 54)),
                  ),
                ),
                const SizedBox(height: 28),
                Text(title, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colorDarkBrown)),
                if (coordinates != null)
                  _buildDigitalOriginMap(title, coordinates!, altitude ?? '', terroir ?? ''),
                const SizedBox(height: 16),
                Text(content, style: const TextStyle(fontSize: 15, height: 1.6, color: colorDarkBrown)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}