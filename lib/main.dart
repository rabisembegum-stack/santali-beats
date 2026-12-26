import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';
import 'package:path_provider/path_provider.dart';

void main() => runApp(const SantaliBeats());

class Song {
  final String id, title, channel, views, time;
  Song(this.id, this.title, this.channel, this.views, this.time);
  String get thumb => 'https://i.ytimg.com/vi/$id/hqdefault.jpg';
  Map toJson() => {'id':id,'title':title,'channel':channel,'views':views,'time':time};
  factory Song.fromJson(Map j) => Song(j['id'],j['title'],j['channel'],j['views'],j['time']);
}

class SantaliBeats extends StatefulWidget {
  const SantaliBeats({super.key});
  @override State<SantaliBeats> createState() => _SState();
}

class _SState extends State<SantaliBeats> {
  final yt = YoutubeExplode();
  List<Song> songs = [], recent = [], playlist = [];
  final fav = <String>{};
  bool loading = true, dark = true, audioMode = false;
  String msg = '', quality = '';
  int tab = 0, playing = 0;
  Color theme = const Color(0xFFF48FB1);
  VideoPlayerController? vc;
  List<MuxedStreamInfo> muxed = [];
  AudioOnlyStreamInfo? audioStream;
  Timer? sleep;
  double speed = 1.0;
  final ctrl = TextEditingController();
  final cats = ['Santali song','Santali dance','Santali status','Santali program','Santali cover','New Santali video'];
  final colors = <String,Color>{'Gold':Colors.amber,'Pink':const Color(0xFFF48FB1),'Green':Colors.green,'Blue':Colors.blue,'Purple':Colors.purple,'Red':Colors.red,'Black':Colors.black};

  @override void initState(){ super.initState(); load('new Santali video song'); }
  @override void dispose(){ vc?.dispose(); sleep?.cancel(); yt.close(); super.dispose(); }

  Future<void> load(String q) async {
    if(q.trim().isEmpty) return;
    setState((){loading=true;msg='';});
    try{
      final r = await yt.search.search(q);
      setState((){
        songs = r.map((v)=>Song(v.id.value, v.title, v.author,
          '${v.engagement.viewCount} views',
          v.duration==null?'':'${v.duration!.inMinutes}:${(v.duration!.inSeconds%60).toString().padLeft(2,'0')}')).toList();
        loading=false; playing=0;
        if(songs.isEmpty) msg='Online nahi aaya, phir try kar';
      });
    }catch(e){ setState((){loading=false;msg='Online nahi aaya, net check kar';}); }
  }

  Future<void> play(int i, {bool audio=false, MuxedStreamInfo? q}) async {
    if(songs.isEmpty) return;
    setState((){playing=i; audioMode=audio; msg='Video load ho raha hai...';});
    try{
      final m = await yt.videos.streamsClient.getManifest(songs[i].id);
      muxed = m.muxed.sortByVideoQuality();
      audioStream = m.audioOnly.withHighestBitrate();
      final stream = audio ? audioStream! : (q ?? muxed.last);
      quality = audio ? 'Song Audio' : (stream as MuxedStreamInfo).videoQualityLabel;
      await vc?.dispose();
      vc = VideoPlayerController.networkUrl(stream.url);
      await vc!.initialize();
      await vc!.setPlaybackSpeed(speed);
      await vc!.play();
      if(!recent.any((s)=>s.id==songs[i].id)) recent.insert(0,songs[i]);
      setState(()=>msg='');
    }catch(e){ setState(()=>msg='Video nahi chala, dusra gaana try kar'); }
  }

  Future<void> download(bool audio) async {
    if(songs.isEmpty) return;
    setState(()=>msg=audio?'Song download ho raha hai...':'Video download ho raha hai...');
    try{
      final m = await yt.videos.streamsClient.getManifest(songs[playing].id);
      final stream = audio ? m.audioOnly.withHighestBitrate() : m.muxed.withHighestBitrate();
      final dir = await getExternalStorageDirectory() ?? await getApplicationDocumentsDirectory();
      final name = songs[playing].title.replaceAll(RegExp(r'[\\/:*?"<>|]'),'');
      final file = File('${dir.path}/$name.${audio?'m4a':'mp4'}');
      final sink = file.openWrite();
      await yt.videos.streamsClient.get(stream).pipe(sink);
      await sink.close();
      setState(()=>msg='Download ho gaya: ${file.path}');
    }catch(e){ setState(()=>msg='Download nahi hua, phir try kar'); }
  }

  Future<void> backup() async {
    final dir = await getApplicationDocumentsDirectory();
    await File('${dir.path}/playlist.json').writeAsString(jsonEncode(playlist.map((s)=>s.toJson()).toList()));
    setState(()=>msg='Playlist backup ho gaya');
  }
  Future<void> restore() async {
    try{
      final dir = await getApplicationDocumentsDirectory();
      final data = jsonDecode(await File('${dir.path}/playlist.json').readAsString()) as List;
      setState((){playlist=data.map((e)=>Song.fromJson(e)).toList();msg='Playlist wapas aa gaya';});
    }catch(e){ setState(()=>msg='Backup nahi mila'); }
  }

  void seek(int sec){
    if(vc==null) return;
    vc!.seekTo(vc!.value.position + Duration(seconds:sec));
  }

  Widget row(Song s,int i)=>InkWell(
    onTap:()=>play(i),
    child:Padding(padding:const EdgeInsets.symmetric(horizontal:10,vertical:8),
      child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Stack(children:[
          Image.network(s.thumb,width:150,height:88,fit:BoxFit.cover,
            errorBuilder:(_,__,___)=>Container(width:150,height:88,color:Colors.grey[800])),
          Positioned(right:4,bottom:4,child:Container(color:Colors.black87,
            padding:const EdgeInsets.symmetric(horizontal:4),
            child:Text(s.time,style:const TextStyle(color:Colors.white,fontSize:12)))),
        ]),
        const SizedBox(width:10),
        Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(s.title,maxLines:2,overflow:TextOverflow.ellipsis,style:TextStyle(fontSize:15,color:dark?Colors.white:Colors.black)),
          Text(s.channel,style:const TextStyle(color:Colors.grey)),
          Text(s.views,style:const TextStyle(color:Colors.grey)),
        ])),
        IconButton(icon:Icon(fav.contains(s.id)?Icons.favorite:Icons.favorite_border,color:fav.contains(s.id)?Colors.red:null),
          onPressed:()=>setState(()=>fav.contains(s.id)?fav.remove(s.id):fav.add(s.id))),
        IconButton(icon:const Icon(Icons.playlist_add),
          onPressed:()=>setState((){if(!playlist.any((e)=>e.id==s.id))playlist.add(s);msg='Playlist mei add ho gaya';})),
      ])));

  Widget listPage(List<Song> items)=>loading
    ? const Center(child:CircularProgressIndicator())
    : items.isEmpty
      ? Center(child:Text(msg.isEmpty?'Koi gaana nahi mila':msg))
      : ListView.builder(itemCount:items.length,itemBuilder:(_,i)=>row(items[i],songs.indexOf(items[i])));

  Widget player(){
    if(songs.isEmpty) return const SizedBox();
    final s=songs[playing];
    return Container(color:dark?Colors.black:Colors.white,child:Column(mainAxisSize:MainAxisSize.min,children:[
      if(vc!=null && vc!.value.isInitialized && !audioMode)
        AspectRatio(aspectRatio:vc!.value.aspectRatio,child:VideoPlayer(vc!))
      else
        Image.network(s.thumb,width:double.infinity,height:90,fit:BoxFit.cover),
      if(msg.isNotEmpty) Padding(padding:const EdgeInsets.all(4),child:Text(msg,style:const TextStyle(color:Colors.amber))),
      Row(children:[
        Expanded(child:Padding(padding:const EdgeInsets.only(left:10),
          child:Text('${s.title}  $quality',maxLines:1,overflow:TextOverflow.ellipsis))),
        IconButton(icon:const Icon(Icons.replay_10),onPressed:()=>seek(-10)),
        IconButton(icon:Icon(vc!=null&&vc!.value.isPlaying?Icons.pause:Icons.play_arrow,size:34),
          onPressed:()=>setState((){if(vc==null){play(playing);}else if(vc!.value.isPlaying){vc!.pause();}else{vc!.play();}})),
        IconButton(icon:const Icon(Icons.forward_10),onPressed:()=>seek(10)),
        IconButton(icon:const Icon(Icons.skip_next),onPressed:()=>play((playing+1)%songs.length,audio:audioMode)),
      ]),
      SingleChildScrollView(scrollDirection:Axis.horizontal,child:Row(children:[
        TextButton.icon(icon:const Icon(Icons.music_note),label:const Text('Song'),onPressed:()=>play(playing,audio:true)),
        TextButton.icon(icon:const Icon(Icons.ondemand_video),label:const Text('Video'),onPressed:()=>play(playing)),
        PopupMenuButton<MuxedStreamInfo>(
          child:const Padding(padding:EdgeInsets.all(8),child:Text('Quality')),
          itemBuilder:(_)=>muxed.map((e)=>PopupMenuItem(value:e,child:Text(e.videoQualityLabel))).toList(),
          onSelected:(e)=>play(playing,q:e)),
        TextButton.icon(icon:const Icon(Icons.download),label:const Text('Video Download'),onPressed:()=>download(false)),
        TextButton.icon(icon:const Icon(Icons.audio_file),label:const Text('Song Download'),onPressed:()=>download(true)),
        PopupMenuButton<double>(
          child:Padding(padding:const EdgeInsets.all(8),child:Text('Speed ${speed}x')),
          itemBuilder:(_)=>[0.5,0.75,1.0,1.25,1.5,2.0].map((e)=>PopupMenuItem(value:e,child:Text('${e}x'))).toList(),
          onSelected:(e){setState(()=>speed=e);vc?.setPlaybackSpeed(e);}),
        PopupMenuButton<int>(
          child:const Padding(padding:EdgeInsets.all(8),child:Text('Sleep Timer')),
          itemBuilder:(_)=>[5,10,15,30,60].map((e)=>PopupMenuItem(value:e,child:Text('$e minute'))).toList(),
          onSelected:(e){sleep?.cancel();sleep=Timer(Duration(minutes:e),()=>vc?.pause());setState(()=>msg='Sleep timer $e minute');}),
      ])),
    ]));
  }

  @override Widget build(BuildContext context){
    final pages=[
      Column(children:[
        Padding(padding:const EdgeInsets.all(10),child:TextField(controller:ctrl,
          decoration:InputDecoration(hintText:'Search song, artist...',
            prefixIcon:const Icon(Icons.search),
            suffixIcon:IconButton(icon:const Icon(Icons.arrow_forward),onPressed:()=>load(ctrl.text)),
            border:OutlineInputBorder(borderRadius:BorderRadius.circular(30))),
          onSubmitted:load)),
        SingleChildScrollView(scrollDirection:Axis.horizontal,
          child:Row(children:cats.map((c)=>Padding(padding:const EdgeInsets.symmetric(horizontal:4),
            child:ActionChip(label:Text(c),onPressed:()=>load(c)))).toList())),
        Expanded(child:listPage(songs)),
      ]),
      songs.isEmpty?listPage(songs):PageView.builder(scrollDirection:Axis.vertical,itemCount:songs.length,
        onPageChanged:(i)=>setState(()=>playing=i),
        itemBuilder:(_,i)=>Stack(fit:StackFit.expand,children:[
          Image.network(songs[i].thumb,fit:BoxFit.cover),
          Center(child:IconButton(icon:const Icon(Icons.play_circle_fill,size:80,color:Colors.white),
            onPressed:()=>play(i))),
          Positioned(left:12,right:70,bottom:30,child:Text(songs[i].title,
            style:const TextStyle(color:Colors.white,fontSize:18,shadows:[Shadow(blurRadius:8)]))),
          Positioned(right:8,bottom:30,child:Column(children:[
            IconButton(icon:const Icon(Icons.favorite,color:Colors.white,size:32),
              onPressed:()=>setState(()=>fav.add(songs[i].id))),
            IconButton(icon:const Icon(Icons.skip_next,color:Colors.white,size:36),
              onPressed:()=>play((i+1)%songs.length)),
          ])),
        ])),
      listPage(songs.where((s)=>fav.contains(s.id)).toList()),
      ListView(children:[
        const ListTile(title:Text('My Playlist',style:TextStyle(fontWeight:FontWeight.bold))),
        ...playlist.map((s)=>row(s,songs.indexOf(s))),
        const ListTile(title:Text('Recently Played',style:TextStyle(fontWeight:FontWeight.bold))),
        ...recent.map((s)=>row(s,songs.indexOf(s))),
        ListTile(leading:const Icon(Icons.backup),title:const Text('Backup Playlist'),onTap:backup),
        ListTile(leading:const Icon(Icons.restore),title:const Text('Restore Playlist'),onTap:restore),
      ]),
      ListView(children:[
        SwitchListTile(title:const Text('Dark Theme'),value:dark,onChanged:(v)=>setState(()=>dark=v)),
        const ListTile(title:Text('Theme Color',style:TextStyle(fontWeight:FontWeight.bold))),
        Wrap(children:colors.entries.map((e)=>Padding(padding:const EdgeInsets.all(6),
          child:ChoiceChip(label:Text(e.key),selected:theme==e.value,
            onSelected:(_)=>setState(()=>theme=e.value)))).toList()),
        const ListTile(leading:Icon(Icons.info),title:Text('About Santali Beats')),
      ]),
    ];
    return MaterialApp(debugShowCheckedModeBanner:false,
      theme:dark?ThemeData.dark(useMaterial3:true):ThemeData.light(useMaterial3:true),
      home:Scaffold(
        appBar:AppBar(backgroundColor:theme,foregroundColor:Colors.white,title:const Text('Santali Beats')),
        body:pages[tab],
        bottomNavigationBar:Column(mainAxisSize:MainAxisSize.min,children:[
          player(),
          NavigationBar(selectedIndex:tab,onDestinationSelected:(i)=>setState(()=>tab=i),
            destinations:const[
              NavigationDestination(icon:Icon(Icons.home),label:'Home'),
              NavigationDestination(icon:Icon(Icons.ondemand_video),label:'Shorts'),
              NavigationDestination(icon:Icon(Icons.favorite),label:'Favourite'),
              NavigationDestination(icon:Icon(Icons.playlist_play),label:'Playlist'),
              NavigationDestination(icon:Icon(Icons.settings),label:'Settings'),
            ]),
        ]),
      ));
  }
}
