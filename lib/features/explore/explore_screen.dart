import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/theme/app_theme.dart';
import '../recipe/brew_setup_screen.dart';
import 'article_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});

  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String _category = 'Semua';
  late final int _dailyFactIndex;

  @override
  void initState() {
    super.initState();
    // Stable for the lifetime of this screen, even when filters change.
    _dailyFactIndex = math.Random().nextInt(4);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final typography = Theme.of(context).textTheme;
    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text(
            'Katalog & Eksplorasi',
            style: TextStyle(
              color: colorDarkBrown,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: true,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(bottom: 140),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16.0,
                  vertical: 8.0,
                ),
                child: buildGlassTextField(
                  controller: _searchController,
                  hint: 'Cari topik belajar atau resep kopi...',
                  icon: Icons.search,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.toLowerCase().trim()),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Jelajahi dunia kopi', style: typography.titleLarge?.copyWith(color: colors.onSurface, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final category in ['Semua', 'Biji Nusantara', 'Brewing', 'Resep'])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(category),
                                selected: _category == category,
                                onSelected: (_) => setState(() => _category = category),
                                selectedColor: colors.primaryContainer,
                                checkmarkColor: colors.onPrimaryContainer,
                                labelStyle: typography.labelLarge?.copyWith(
                                  color: _category == category ? colors.onPrimaryContainer : colors.onSurface,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (_category == 'Semua' && _searchQuery.isEmpty) _buildDailyFactBanner(),
              if (_category == 'Semua' || _category == 'Biji Nusantara') ...[
                _buildSectionTitle('Ensiklopedia Biji Nusantara', 'Tekan kartu untuk membaca profil dan asal kopi.'),
                _buildHorizontalAtlasList(),
                const SizedBox(height: 24),
              ],
              if (_category == 'Semua' || _category == 'Brewing') ...[
                _buildSectionTitle('Sains Penyeduhan (Brewing)', 'Pelajari teknik ekstraksi kopi.'),
                _buildVerticalScienceList(context),
              ],
              if (_category == 'Resep' || (_category == 'Semua' && _searchQuery.isNotEmpty)) ...[
                _buildSectionTitle('Resep Komunitas', 'Temukan resep publik dari Bean2Cup.'),
                _buildRecipeSearchResults(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRecipeSearchResults() {
    return StreamBuilder<List>(
      stream: Supabase.instance.client
          .from('recipes')
          .stream(primaryKey: ['id']),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: Text('Resep belum bisa dimuat. Periksa koneksi dan coba lagi.')),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: CircularProgressIndicator(color: colorDarkBrown),
            ),
          );
        }
        final results = (snapshot.data ?? []).where((data) {
          return (data['is_public'] ?? true) == true &&
              (data['title']
                      ?.toString()
                      .toLowerCase()
                      .contains(_searchQuery) ??
                  false);
        }).toList();

        if (results.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Text(
                'Resep tidak ditemukan.',
                style: TextStyle(color: colorWarmGray, fontSize: 13),
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final data = results[index];
            return buildGlassCard(
              margin: const EdgeInsets.only(bottom: 12),
              radius: 20,
              child: ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.network(
                    data['thumbnail']?.toString() ?? '',
                    width: 50,
                    height: 50,
                    fit: BoxFit.cover,
                    errorBuilder: (c, e, s) => const Icon(Icons.broken_image),
                  ),
                ),
                title: Text(
                  data['title']?.toString() ?? '',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: colorDarkBrown,
                  ),
                ),
                subtitle: Text(
                  data['author']?.toString() ?? '',
                  style: const TextStyle(fontSize: 12, color: colorWarmGray),
                ),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BrewSetupScreen(recipeData: data),
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildDailyFactBanner() {
    final coffeeFacts = [
      {
        'title': 'Mitos Kopi Gilingan Gosong',
        'desc':
            'Banyak yang mengira air mendidih 100°C bagus untuk kopi. Faktanya, suhu terlalu panas akan membakar minyak halus kopi dan meninggalkan rasa pahit arang abu gosong yang merusak citarasa asli.'
      },
      {
        'title': 'Kenapa Dinamakan Honey Process?',
        'desc':
            'Proses fermentasi "Honey" sama sekali tidak memakai madu lebah. Istilah ini dipakai karena lendir buah (mucilage) yang lengket dibiarkan mengering di jemuran, membuat biji kopi berwarna cokelat keemasan mirip lumatan madu.'
      },
      {
        'title': 'Kamera Pertama di Dunia Demi Kopi',
        'desc':
            'Webcam pertama di dunia diciptakan oleh ilmuwan Universitas Cambridge hanya untuk menyorot teko kopi di ruang laboratorium. Tujuannya agar mereka tahu teko kosong atau penuh tanpa perlu berjalan jauh.'
      },
      {
        'title': 'Wadah Penyimpanan Terbaik',
        'desc':
            'Kopi sangat anti terhadap udara bebas, lembab, dan cahaya matahari. Menyimpan kopi di dalam kulkas adalah kesalahan fatal karena kopi bertindak sebagai spons yang menyerap bau makanan di sekitarnya.'
      }
    ];

    final selectedFact = coffeeFacts[_dailyFactIndex];

    return GestureDetector(
      onTap: () {
        showDialog(
          context: context,
          builder: (c) => AlertDialog(
            backgroundColor: colorLightPeach,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
            title: Text(
              selectedFact['title']!,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: colorDarkBrown,
              ),
            ),
            content: Text(
              selectedFact['desc']!,
              style: const TextStyle(height: 1.5),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text(
                  'Menarik!',
                  style: TextStyle(
                    color: colorDarkBrown,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              )
            ],
          ),
        );
      },
      child: buildGlassCard(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        padding: const EdgeInsets.all(20),
        radius: 24,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: colorSoftPeach,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                'FAKTA HARI INI (KLIK ME)',
                style: TextStyle(
                  color: colorDarkBrown,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              selectedFact['title']!,
              style: const TextStyle(
                color: colorDarkBrown,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              selectedFact['desc']!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: colorDarkBrown,
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorDarkBrown,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: colorWarmGray),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalAtlasList() {
    final beans = [
      {
        'title': 'Kopi Gayo, Aceh',
        'desc':
            'Tumbuh subur di dataran tinggi tanah Gayo. Karakter utamanya adalah bodi tebal (full bodi), tingkat keasaman rendah, dengan aroma rempah (spicy) dan rasa manis cokelat bumi yang tertinggal kuat di lidah.',
        'short': 'Earthy, low acidity, & rempah cokelat',
        'img':
            'https://images.unsplash.com/photo-1559525839-b184a4d698c7?w=500',
        'coords': '4.6951° N, 96.8428° E',
        'alt': '1,200 - 1,700 MASL',
        'terroir': 'Tanah Vulkanis Andosol & Naungan Pohon Lamtoro'
      },
      {
        'title': 'Kopi Kintamani, Bali',
        'desc':
            'Sangat unik karena pohon kopi ditanam berdampingan dengan kebun jeruk buah. Proses ini menghasilkan rasa kopi yang sangat segar (clean taste), bodi ringan, dengan sensasi keasaman buah jeruk citrus alami.',
        'short': 'Citrusy, wangi floral, & bodi ringan',
        'img':
            'https://images.unsplash.com/photo-1611162458324-aae1eb4129a4?w=500',
        'coords': '8.2435° S, 115.3306° E',
        'alt': '1,000 - 1,400 MASL',
        'terroir': 'Sistem Subak Abian, Polikultur bersama Jeruk Bali'
      },
      {
        'title': 'Kopi Toraja, Sulawesi',
        'desc':
            'Salah satu kopi legendaris Nusantara yang mendunia. Memiliki catatan rasa yang sangat kaya, perpaduan kayu manis hutan, sensasi karamel manis yang kental, dan tingkat keasaman buah matang yang seimbang.',
        'short': 'Full bodi, aroma kayu manis & karamel',
        'img':
            'https://images.unsplash.com/photo-1587734195503-904fca47e0e9?w=500',
        'coords': '3.1040° S, 119.8631° E',
        'alt': '1,400 - 1,800 MASL',
        'terroir': 'Pegunungan Sesean, Kelembaban Tinggi & Zat Besi Tinggi'
      },
    ];

    final query = _searchQuery;
    final filteredBeans = beans.where((item) => query.isEmpty ||
      '${item['title']} ${item['desc']} ${item['short']}'.toLowerCase().contains(query)).toList();
    if (filteredBeans.isEmpty) return _emptySearchState();
    return SizedBox(
      height: 180,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        scrollDirection: Axis.horizontal,
        itemCount: filteredBeans.length,
        itemBuilder: (context, index) {
          final item = filteredBeans[index];
          return GestureDetector(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ArticleDetailScreen(
                    title: item['title']!,
                    content: item['desc']!,
                    icon: '🌍',
                    coordinates: item['coords'],
                    altitude: item['alt'],
                    terroir: item['terroir'],
                  ),
                ),
              );
            },
            child: Container(
              width: 150,
              margin: const EdgeInsets.only(right: 16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: colorDarkBrown.withAlpha((0.1 * 255).toInt()),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  )
                ],
                image: DecorationImage(
                  image: NetworkImage(item['img']!),
                  fit: BoxFit.cover,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      Colors.black.withAlpha((0.85 * 255).toInt()),
                      Colors.transparent
                    ],
                  ),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title']!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item['short']!,
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    )
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildVerticalScienceList(BuildContext context) {
    final articles = [
      {
        'title': 'Panduan Ukuran Gilingan (Grind Size)',
        'desc':
            'Kenapa V60 butuh gilingan medium sementara Espresso butuh gilingan halus? Pelajari pengaruhnya pada ekstraksi.',
        'icon': '☕',
        'content':
            'Ukuran gilingan (grind size) adalah kunci utama dalam mengekstraksi rasa kopi. Semakin halus gilingan, semakin luas permukaan kopi yang bersentuhan dengan air, sehingga ekstraksi berjalan cepat (cocok untuk Espresso yang hanya diseduh 20-30 detik).\n\nMetode manual brew seperti V60 membutuhkan tingkat gilingan medium-coarse agar aliran air stabil tanpa menyebabkan over-ekstraksi rasa pahit.'
      },
      {
        'title': 'Rasio Air dan Kopi yang Ideal',
        'desc':
            'Golden ratio 1:15 vs 1:18. Temukan takaran yang pas untuk profil rasa yang Anda cari.',
        'icon': '⚖️',
        'content':
            'Rasio seduh menentukan seberapa pekat (bodi) atau ringan minuman kopi Anda. Angka 1:15 berarti 1 gram kopi diseduh dengan 15 ml air.\n\nRasio 1:15 (Strong): Menghasilkan kopi dengan bodi yang tebal dan rasa yang intens. Cocok untuk biji kopi yang akan dicampur susu.\n\nRasio 1:18 (Mild): Menghasilkan kopi yang lebih ringan, sangat menonjolkan aroma floral atau keasaman (acidity) buah yang lembut, cocok untuk kopi single origin jenis Arabica.'
      },
      {
        'title': 'Pentingnya Tahap Blooming',
        'desc':
            'Mengapa kita harus menuangkan sedikit air di awal dan menunggu 30 detik? Ini rahasia gas CO2.',
        'icon': '💧',
        'content':
            'Saat biji kopi disangrai (roasting), gas karbon dioksida (CO2) terperangkap di dalam biji. Jika kita langsung menuangkan semua air panas sekaligus saat menyeduh, gas CO2 ini akan mendesak keluar dan menghalangi air untuk mengekstrak bubuk kopi dengan sempurna.\n\nCO2 ini rahasia gas CO2 yang dikeluarkan bubuk kopi pasca roasting.'
      },
    ];

    final filteredArticles = articles.where((article) => _searchQuery.isEmpty ||
      '${article['title']} ${article['desc']} ${article['content']}'.toLowerCase().contains(_searchQuery)).toList();
    if (filteredArticles.isEmpty) return _emptySearchState();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: filteredArticles.map((article) {
          return buildGlassCard(
            margin: const EdgeInsets.only(bottom: 12),
            radius: 16,
            child: ListTile(
              contentPadding: const EdgeInsets.all(10),
              leading: Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withAlpha((0.5 * 255).toInt()),
                  borderRadius: BorderRadius.circular(12),
                ),
                alignment: Alignment.center,
                child: Text(
                  article['icon']!,
                  style: const TextStyle(fontSize: 22),
                ),
              ),
              title: Text(
                article['title']!,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                  color: colorDarkBrown,
                ),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 4.0),
                child: Text(
                  article['desc']!,
                  style: const TextStyle(
                    fontSize: 12,
                    color: colorWarmGray,
                    height: 1.3,
                  ),
                ),
              ),
              trailing: const Icon(
                Icons.arrow_forward_ios_rounded,
                size: 14,
                color: colorDarkBrown,
              ),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => ArticleDetailScreen(
                    title: article['title']!,
                    content: article['content']!,
                    icon: article['icon']!,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
  Widget _emptySearchState() => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
    child: Center(
      child: Column(
        children: [
          Icon(Icons.search_off_rounded, size: 36, color: Theme.of(context).colorScheme.onSurfaceVariant),
          const SizedBox(height: 8),
          Text('Belum ada hasil yang cocok.', style: Theme.of(context).textTheme.bodyMedium),
        ],
      ),
    ),
  );

}