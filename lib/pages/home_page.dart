import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:quran/pages/read_surah_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();
  final TextEditingController _searchController = TextEditingController();

  late Future<List> futureSurah;
  List surahList = [];
  List filteredSurahList = [];

  int itemsPerPage = 20;
  int currentLength = 20;

  @override
  void initState() {
    super.initState();

    futureSurah = getDataAPI();

    _scrollController.addListener(() {
      if (_scrollController.position.pixels ==
          _scrollController.position.maxScrollExtent) {
        loadMore();
      }
    });

    // Listener untuk search
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    String query = _searchController.text.toLowerCase();

    setState(() {
      if (query.isEmpty) {
        filteredSurahList = surahList;
        currentLength = (surahList.length < 20) ? surahList.length : 20;
      } else {
        filteredSurahList = surahList.where((surah) {
          String namaLatin = surah['namaLatin'].toString().toLowerCase();
          String arti = surah['arti'].toString().toLowerCase();
          String nomor = surah['nomor'].toString();

          return namaLatin.contains(query) ||
              arti.contains(query) ||
              nomor.contains(query);
        }).toList();
        currentLength = filteredSurahList.length;
      }
    });
  }

  void loadMore() {
    if (_searchController.text.isNotEmpty)
      return; // Jangan load more saat search
    if (currentLength >= surahList.length) return;

    setState(() {
      currentLength += itemsPerPage;
      if (currentLength > surahList.length) {
        currentLength = surahList.length;
      }
    });
  }

  Future<List> getDataAPI() async {
    final response = await http.get(
      Uri.parse("https://equran.id/api/v2/surat"),
    );

    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data'];
    } else {
      throw Exception('Gagal mengambil data surat');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          "Quran App",
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            letterSpacing: 1,
            color: Color(0xFF186351),
          ),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(
              _searchController.text.isNotEmpty ? Icons.close : Icons.search,
              color: const Color(0xFF186351),
              size: 25,
            ),
            onPressed: () {
              if (_searchController.text.isNotEmpty) {
                _searchController.clear();
              }
            },
          ),
        ],
      ),

      body: FutureBuilder<List>(
        future: futureSurah,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFF186351)),
            );
          }

          if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          }

          if (!snapshot.hasData) {
            return const Center(child: Text("Gagal memuat data"));
          }

          final List surahs = snapshot.data!;

          if (surahList.isEmpty) {
            surahList = surahs;
            filteredSurahList = surahs;
            currentLength = (surahList.length < 20) ? surahList.length : 20;
          }

          int totalAyat = surahs.fold(
            0,
            (sum, s) => sum + s['jumlahAyat'] as int,
          );

          return ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(20),
            children: [
              _lastReadCard(),

              const SizedBox(height: 30),

              _buildSearchBar(),

              const SizedBox(height: 24),

              _buildInformCard(
                totalSurah: surahs.length,
                totalAyat: totalAyat,
                totalJuz: 30,
              ),

              const SizedBox(height: 24),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "All Surah",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF186351),
                    ),
                  ),
                  if (_searchController.text.isNotEmpty)
                    Text(
                      "${filteredSurahList.length} hasil",
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    ),
                ],
              ),

              const SizedBox(height: 16),

              // List Surah
              filteredSurahList.isEmpty && _searchController.text.isNotEmpty
                  ? _buildEmptySearch()
                  : ListView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount:
                          currentLength +
                          (_searchController.text.isEmpty &&
                                  currentLength < filteredSurahList.length
                              ? 1
                              : 0),
                      itemBuilder: (context, index) {
                        if (index == currentLength &&
                            _searchController.text.isEmpty) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: currentLength == surahList.length
                                  ? const Text("")
                                  : const CircularProgressIndicator(),
                            ),
                          );
                        }

                        final surah = filteredSurahList[index];
                        return _buildSurahItem(surah);
                      },
                    ),

              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _buildEmptySearch() {
    return Container(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.search_off, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(
            "Surah tidak ditemukan",
            style: TextStyle(
              fontSize: 16,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Coba kata kunci lain",
            style: TextStyle(fontSize: 14, color: Colors.grey[400]),
          ),
        ],
      ),
    );
  }

  Widget _lastReadCard() {
    return Container(
      width: double.infinity,
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0D4A3B), Color(0xFF186351), Color(0xFF28A57E)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF186351).withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            top: -20,
            right: -20,
            child: Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.1),
              ),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.white.withOpacity(0.05),
              ),
            ),
          ),

          Padding(
            padding: const EdgeInsets.all(24),
            child: Row(
              children: [
                Expanded(
                  flex: 2,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: const [
                          Icon(
                            Icons.menu_book,
                            color: Colors.white70,
                            size: 16,
                          ),
                          SizedBox(width: 6),
                          Text(
                            "Last Read",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const Text(
                        "ةحتافلا",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          height: 1.2,
                        ),
                      ),
                      const Text(
                        "Al-Fatiha",
                        style: TextStyle(color: Colors.white, fontSize: 18),
                      ),
                      const Text(
                        "The Opening",
                        style: TextStyle(color: Colors.white70, fontSize: 14),
                      ),
                      const SizedBox(height: 16),
                      SizedBox(
                        height: 38,
                        child: ElevatedButton.icon(
                          onPressed: () {},
                          icon: const Icon(Icons.play_arrow, size: 20),
                          label: const Text("Continue"),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: const Color(0xFF186351),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Image.asset(
                    'assets/images/quran.png',
                    height: 150,
                    fit: BoxFit.contain,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: "Search Surah",
          hintStyle: TextStyle(color: Colors.grey[400]),
          prefixIcon: const Icon(
            Icons.search,
            color: Color(0xFF186351),
            size: 22,
          ),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.grey),
                  onPressed: () {
                    _searchController.clear();
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
        ),
      ),
    );
  }

  Widget _buildInformCard({
    required int totalSurah,
    required int totalAyat,
    required int totalJuz,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF186351).withOpacity(0.1),
            const Color(0xFF28A57E).withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildInfoItem(Icons.book, "$totalSurah", "Surah"),
          Container(width: 1, height: 30, color: Colors.grey[300]),
          _buildInfoItem(Icons.article, "$totalAyat", "Ayat"),
          Container(width: 1, height: 30, color: Colors.grey[300]),
          _buildInfoItem(Icons.menu_book, "$totalJuz", "Juz"),
        ],
      ),
    );
  }

  Widget _buildSurahItem(surah) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.08),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => ReadSurahPage(surah: surah),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF186351), Color(0xFF28A57E)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(
                      surah['nomor'].toString(),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 16),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        surah['namaLatin'],
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                      Text(
                        surah['arti'],
                        style: TextStyle(color: Colors.grey[600], fontSize: 13),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          _buildBadge(
                            '${surah['jumlahAyat']} Ayat',
                            Icons.format_list_numbered,
                          ),
                          const SizedBox(width: 8),
                          _buildBadge(surah['tempatTurun'], Icons.location_on),
                        ],
                      ),
                    ],
                  ),
                ),

                Text(
                  surah['nama'],
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF186351),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoItem(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF186351), size: 20),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: Color(0xFF186351),
          ),
        ),
        Text(label, style: TextStyle(color: Colors.grey[600], fontSize: 12)),
      ],
    );
  }

  Widget _buildBadge(String text, IconData icon) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFF186351).withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: const Color(0xFF186351)),
          const SizedBox(width: 4),
          Text(
            text,
            style: const TextStyle(
              color: Color(0xFF186351),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
