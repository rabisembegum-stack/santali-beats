import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';

void main() => runApp(const SantaliBeats());

class Song {
  final String id, title, channel, views, time;
  Song(this.id, this.title, this.channel, this.views, this.time);
  String get thumb => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
}

class SantaliBeats extends StatefulWidget {
  const SantaliBeats({super.key});
  @override
  State<SantaliBeats> createState() => _SState();
}

class _SState extends State<SantaliBeats> {
  List<Song> songs = [];
  bool loading = true;
  String msg = '';
  int tab = 0, playing = 0;
  bool paused = false;
  Color theme = const Color(0xFFF48FB1);
  final fav = <String>{};
  final ctrl = TextEditingController();
  final cats = ['Santali song','Santali dance','Santali status',
    'Santali program','Santali cover','New Santali video'];
  final colors = <String, Color>{
    'Gold': Colors.amber, 'Pink': const Color(0xFFF48FB1),
    'Green': Colors.green, 'Blue': Colors.blue,
    'Purple': Colors.purple, 'Red': Colors.red, 'Black': Colors.black,
  };

  @override
  void initState() { super.initState(); load('new Santali video song'); }

  String txt(dynamic v) {
    if (v is Map) {
      if (v['simpleText'] != null) return v['simpleText'].toString();
      if (v['runs'] is List) {
        return (v['runs'] as List).map((e) => e['text'] ?? '').join();
      }
    }
    return '';
  }

  void collect(dynamic v, List<Song> out) {
    if (v is Map) {
      final r = v['videoRenderer'];
      if (r is Map && r['videoId'] != null) {
        out.add(Song(
          r['videoId'].toString(),
          txt(r['title']),
          txt(r['ownerText']),
          txt(r['viewCountText']),
          txt(r['lengthText']),
        ));
      }
      for (final e in v.values) collect(e, out);
    } else if (v is List) {
      for (final e in v) collect(e, out);
    }
  }

  Future<void> load(String q) async {
    if (q.trim().isEmpty) return;
    setState(() { loading = true; msg = ''; });
    try {
      final client = HttpClient();
      final req = await client.postUrl(Uri.parse(
        'https://www.youtube.com/youtubei/v1/search'
        '?key=AIzaSyAO_FJ2SlqU8Q4STEHLGCilw_Y9_11qcW8'));
      req.headers.contentType = ContentType.json;
      req.write(jsonEncode({
        'context': {'client': {
          'clientName': 'WEB', 'clientVersion': '2.20240101.00.00'}},
        'query': q,
      }));
      final res = await req.close();
      final body = await res.transform(utf8.decoder).join();
      final out = <Song>[];
      collect(jsonDecode(body), out);
      setState(() {
        songs = out;
        loading = false;
        playing = 0;
        if (out.isEmpty) msg = 'Online nahi aaya, phir try kar';
      });
    } catch (e) {
      setState(() { loading = false; msg = 'Online nahi aaya, net check kar'; });
    }
  }

  Widget row(Song s, int i) => InkWell(
        onTap: () => setState(() { playing = i; paused = false; }),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Stack(children: [
              Image.network(s.thumb, width: 150, height: 88,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(
                      width: 150, height: 88, color: Colors.grey[800])),
              Positioned(right: 4, bottom: 4, child: Container(
                color: Colors.black87,
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(s.time, style: const TextStyle(
                    color: Colors.white, fontSize: 12)),
              )),
            ]),
            const SizedBox(width: 10),
            Expanded(child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(s.title, maxLines: 2, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 15)),
                Text(s.channel, style: const TextStyle(color: Colors.grey)),
                Text(s.views, style: const TextStyle(color: Colors.grey)),
              ],
            )),
            IconButton(
              icon: Icon(fav.contains(s.id)
                  ? Icons.favorite : Icons.favorite_border,
                  color: fav.contains(s.id) ? Colors.red : Colors.white),
              onPressed: () => setState(() =>
                  fav.contains(s.id) ? fav.remove(s.id) : fav.add(s.id)),
            ),
          ]),
        ),
      );

  Widget listPage(List<Song> items) => loading
      ? const Center(child: CircularProgressIndicator())
      : items.isEmpty
          ? Center(child: Text(msg.isEmpty ? 'Koi gaana nahi mila' : msg,
              style: const TextStyle(color: Colors.white)))
          : ListView.builder(
              itemCount: items.length,
              itemBuilder: (_, i) => row(items[i], songs.indexOf(items[i])));

  @override
  Widget build(BuildContext context) {
    final pages = [
      Column(children: [
        Padding(
          padding: const EdgeInsets.all(10),
          child: TextField(
            controller: ctrl,
            style: const TextStyle(color: Colors.white),
            decoration: InputDecoration(
              hintText: 'Search Santali song...',
              hintStyle: const TextStyle(color: Colors.grey),
              prefixIcon: const Icon(Icons.search, color: Colors.white),
              suffixIcon: IconButton(
                icon: const Icon(Icons.arrow_forward, color: Colors.white),
                onPressed: () => load(ctrl.text)),
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30)),
            ),
            onSubmitted: load,
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: cats.map((c) => Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: ActionChip(label: Text(c), onPressed: () => load(c)),
          )).toList()),
        ),
        Expanded(child: listPage(songs)),
      ]),
      songs.isEmpty ? listPage(songs) : PageView.builder(
        scrollDirection: Axis.vertical,
        itemCount: songs.length,
        onPageChanged: (i) => setState(() => playing = i),
        itemBuilder: (_, i) => Stack(fit: StackFit.expand, children: [
          Image.network(songs[i].thumb, fit: BoxFit.cover),
          Positioned(left: 12, right: 70, bottom: 30,
            child: Text(songs[i].title,
                style: const TextStyle(color: Colors.white, fontSize: 18,
                    shadows: [Shadow(blurRadius: 8)]))),
          Positioned(right: 8, bottom: 30, child: Column(children: [
            IconButton(
              icon: const Icon(Icons.favorite, color: Colors.white, size: 32),
              onPressed: () => setState(() => fav.add(songs[i].id))),
            IconButton(
              icon: const Icon(Icons.skip_next, color: Colors.white, size: 36),
              onPressed: () => setState(() =>
                  playing = (playing + 1) % songs.length)),
          ])),
        ]),
      ),
      listPage(songs.where((s) => fav.contains(s.id)).toList()),
      ListView(children: [
        const ListTile(title: Text('Theme Color',
            style: TextStyle(color: Colors.white,
                fontWeight: FontWeight.bold))),
        Wrap(children: colors.entries.map((e) => Padding(
          padding: const EdgeInsets.all(6),
          child: ChoiceChip(
            label: Text(e.key), selected: theme == e.value,
            onSelected: (_) => setState(() => theme = e.value)),
        )).toList()),
        const ListTile(
          leading: Icon(Icons.info, color: Colors.white),
          title: Text('About Santali Beats',
              style: TextStyle(color: Colors.white))),
      ]),
    ];

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: theme, foregroundColor: Colors.white,
          title: const Text('Recommended'),
        ),
        drawer: Drawer(
          backgroundColor: Colors.black,
          child: ListView(children: [
            DrawerHeader(
              decoration: BoxDecoration(color: theme),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.music_note, size: 52, color: Colors.amber),
                  Text('Santali Beats',
                      style: TextStyle(color: Colors.white, fontSize: 24)),
                ],
              ),
            ),
            for (final e in [
              [Icons.explore, 'Discover', 0],
              [Icons.ondemand_video, 'Video', 1],
              [Icons.library_music, 'Library', 0],
              [Icons.settings, 'Settings', 3],
              [Icons.favorite, 'Favourite', 2],
              [Icons.info, 'About', 3],
            ])
              ListTile(
                leading: Icon(e[0] as IconData, color: Colors.white),
                title: Text(e[1] as String,
                    style: const TextStyle(color: Colors.white)),
                onTap: () {
                  setState(() => tab = e[2] as int);
                  Navigator.pop(context);
                },
              ),
          ]),
        ),
        body: pages[tab],
        bottomNavigationBar: Column(mainAxisSize: MainAxisSize.min, children: [
          if (songs.isNotEmpty)
            Container(
              color: Colors.black,
              child: Row(children: [
                Image.network(songs[playing].thumb,
                    width: 90, height: 52, fit: BoxFit.cover),
                const SizedBox(width: 10),
                Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(songs[playing].title, maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: Colors.white)),
                    Text(songs[playing].channel,
                        style: const TextStyle(color: Colors.grey)),
                  ],
                )),
                IconButton(
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause,
                      color: Colors.white, size: 32),
                  onPressed: () => setState(() => paused = !paused)),
                IconButton(
                  icon: const Icon(Icons.skip_next,
                      color: Colors.white, size: 32),
                  onPressed: () => setState(() =>
                      playing = (playing + 1) % songs.length)),
              ]),
            ),
          NavigationBar(
            selectedIndex: tab,
            onDestinationSelected: (i) => setState(() => tab = i),
            destinations: const [
              NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
              NavigationDestination(
                  icon: Icon(Icons.ondemand_video), label: 'Shorts'),
              NavigationDestination(
                  icon: Icon(Icons.favorite), label: 'Favourite'),
              NavigationDestination(
                  icon: Icon(Icons.settings), label: 'Settings'),
            ],
          ),
        ]),
      ),
    );
  }
}
