import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import 'flavor_node.dart';

class InteractiveWheelScreen extends StatefulWidget {
  const InteractiveWheelScreen({super.key});
  @override
  State<InteractiveWheelScreen> createState() => _InteractiveWheelScreenState();
}

class _InteractiveWheelScreenState extends State<InteractiveWheelScreen> {
  late FlavorNode rootNode;
  late FlavorNode currentNode;
  List<FlavorNode> history = [];

  @override
  void initState() {
    super.initState();
    rootNode = FlavorNode('Roda Rasa\nKopi', 'Tekan salah satu kategori di sekeliling untuk menjelajahi detail rasa.', Colors.brown.shade800, [
      FlavorNode('Manis\n(Sweet)', 'Kesan manis alami hasil dari proses karamelisasi gula alami kopi.', Colors.orange.shade400, [
        FlavorNode('Gula', 'Manis legit lengket. Contoh: Gula Aren, Madu, Karamel.', Colors.amber.shade700),
        FlavorNode('Cokelat', 'Pahit-manis khas kakao seperti Dark Chocolate.', Colors.brown.shade700),
        FlavorNode('Kacang', 'Sensasi gurih khas kacang tanah atau almond sangrai.', Colors.brown.shade300),
      ]),
      FlavorNode('Buah\n(Fruity)', 'Karakter rasa manis asam menyegarkan khas buah.', Colors.red.shade500, [
        FlavorNode('Jeruk (Citrus)', 'Asam tajam menyegarkan seperti Jeruk Purut atau Lemon.', Colors.orange.shade300),
        FlavorNode('Buah Tropis', 'Aroma eksotis kuat. Contoh: Leci, Mangga, Markisa.', Colors.pink.shade400),
        FlavorNode('Melon', 'Manis lembut berair seperti melon hijau.', Colors.lightGreen.shade400),
      ]),
      FlavorNode('Bunga\n(Floral)', 'Aroma harum ringan khas taman bunga atau teh tembakau.', Colors.pink.shade300, [
        FlavorNode('Bunga Putih', 'Aroma melati atau kamomil yang wangi manis.', Colors.white70),
        FlavorNode('Bunga Merah', 'Aroma bunga pekat seperti Rosela atau Mawar.', Colors.pink.shade500),
      ]),
      FlavorNode('Rempah\n(Spices)', 'Aroma kompleks bumbu rempah penambah kehangatan rasa.', Colors.red.shade900, [
        FlavorNode('Pedas', 'Sensasi hangat lada hitam atau jahe.', Colors.redAccent.shade700),
        FlavorNode('Manis Rempah', 'Wangi kayu manis atau cengkeh.', Colors.orange.shade800),
      ]),
      FlavorNode('Roasted', 'Karakter rasa gosong/sangrai akibat temperatur mesin roasting.', Colors.grey.shade800, [
        FlavorNode('Biji-bijian', 'Aroma sereal atau roti panggang segar.', Colors.orange.shade200),
        FlavorNode('Asap', 'Aroma arang pekat atau gula gosong.', Colors.grey.shade600),
      ]),
      FlavorNode('Herbal &\nSayur', 'Rasa organik dedaunan mentah atau sayur matang.', Colors.green.shade600, [
        FlavorNode('Daun Herbal', 'Wangi serai, mint, atau teh tembakau.', Colors.green.shade400),
        FlavorNode('Sayur', 'Aroma kacang polong atau brokoli rebus.', Colors.lightGreen.shade600),
      ]),
      FlavorNode('Fermentasi', 'Keasaman tajam beralkohol hasil pengolahan pasca panen.', Colors.deepPurple.shade400, [
        FlavorNode('Tape / Wine', 'Aroma tape matang atau kismis kering.', Colors.purple.shade600),
        FlavorNode('Asam Cuka', 'Keasaman menyengat mirip cuka apel.', Colors.yellow.shade700),
      ]),
      FlavorNode('Lain-lain', 'Aroma defect akibat penyimpanan buruk atau terroir tanah.', Colors.blueGrey.shade600, [
        FlavorNode('Tanah', 'Aroma lumut atau debu tanah lembab.', Colors.brown.shade500),
        FlavorNode('Kayu', 'Sensasi serbuk kayu kering atau karton.', Colors.brown.shade200),
      ]),
    ]);
    currentNode = rootNode;
  }

  void _navigateToChild(FlavorNode child) {
    setState(() {
      history.add(currentNode);
      currentNode = child;
    });
  }

  void _navigateBack() {
    if (history.isNotEmpty) {
      setState(() {
        currentNode = history.removeLast();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    const double orbitCenterY = 210.0;
    const double orbitRadius = 120.0;
    final bool hasChildren = currentNode.children.isNotEmpty;

    return AppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: const Text('Roda Rasa Nusantara', style: TextStyle(color: colorDarkBrown, fontWeight: FontWeight.bold)),
          centerTitle: true,
          leading: history.isNotEmpty
              ? IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: colorDarkBrown), onPressed: _navigateBack)
              : null,
        ),
        body: Column(
          children: [
            SizedBox(
              height: 380,
              width: screenWidth,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (hasChildren)
                    Positioned(
                      top: orbitCenterY - orbitRadius,
                      left: (screenWidth / 2) - orbitRadius,
                      child: Container(
                        width: orbitRadius * 2,
                        height: orbitRadius * 2,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white.withAlpha((0.5 * 255).toInt()), width: 1.5),
                        ),
                      ),
                    ),
                  if (hasChildren)
                    ...List.generate(currentNode.children.length, (index) {
                      final childNode = currentNode.children[index];
                      final double angle = (2 * math.pi * index) / currentNode.children.length - (math.pi / 2);
                      final double x = (screenWidth / 2) + orbitRadius * math.cos(angle);
                      final double y = orbitCenterY + orbitRadius * math.sin(angle);
                      return Positioned(
                        left: x - 37.5,
                        top: y - 37.5,
                        child: GestureDetector(
                          onTap: () => _navigateToChild(childNode),
                          child: Container(
                            width: 75,
                            height: 75,
                            decoration: BoxDecoration(
                              color: childNode.color.withAlpha((0.9 * 255).toInt()),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(color: colorDarkBrown.withAlpha((0.15 * 255).toInt()), blurRadius: 8, offset: const Offset(0, 3))
                              ],
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              childNode.name,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: childNode.color.computeLuminance() > 0.5 ? colorDarkBrown : Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      );
                    }),
                  Positioned(
                    top: orbitCenterY - 52,
                    left: (screenWidth / 2) - 52,
                    child: GestureDetector(
                      onTap: _navigateBack,
                      child: Container(
                        width: 104,
                        height: 104,
                        decoration: BoxDecoration(
                          color: currentNode.color,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(color: colorDarkBrown.withAlpha((0.25 * 255).toInt()), blurRadius: 14, offset: const Offset(0, 5))
                          ],
                          border: Border.all(color: Colors.white, width: 3),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          currentNode.name.replaceAll('\n', ' '),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: currentNode.color.computeLuminance() > 0.5 ? colorDarkBrown : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: buildGlassCard(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.all(24.0),
                radius: 32,
                child: SizedBox(
                  width: double.infinity,
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          currentNode.name.replaceAll('\n', ' '),
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: colorDarkBrown),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          currentNode.description,
                          style: const TextStyle(fontSize: 15, height: 1.5, color: colorDarkBrown),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 110),
          ],
        ),
      ),
    );
  }
}