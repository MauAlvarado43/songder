import 'song.dart';
import 'song_source.dart';

/// Songs shown before signing in.
List<Song> demoSongs(SongSource source) => [
  for (final (tag, song) in _songs)
    if (source.value.isEmpty || source.value == tag) song,
];

Song _song(String id, String title, List<String> artists, String cover) =>
    Song(id: id, title: title, artists: artists, cover: 'https://i.scdn.co/image/ab67616d0000b273$cover');

final _songs = [
  ('rock', _song('4VqPOruhp5EdPBeR92t6lQ', 'Uprising', ['Muse'], 'b6d4566db0d12894a1a3b7a2')),
  ('pop', _song('0VjIjW4GlUZAMYd2vXMi3b', 'Blinding Lights', ['The Weeknd'], '8863bc11d2aa12b54f5aeb36')),
  ('rock', _song('3AJwUDP919kvQ9QcozQPxg', 'Yellow', ['Coldplay'], '9164bafe9aaa168d93f4816a')),
  ('classics', _song('5ChkMS8OtdzJeqyybCc9R5', 'Billie Jean', ['Michael Jackson'], '4121faee8df82c526cbab2be')),
  ('pop', _song('1BxfuPKGuaTgP7aM0Bbdwr', 'Cruel Summer', ['Taylor Swift'], 'e787cffec20aa2a396a61647')),
  ('rock', _song('70LcF31zb1H0PyJoS1Sx1r', 'Creep', ['Radiohead'], 'ec548c00d3ac2f10be73366d')),
  ('classics', _song('2374M0fQpWi3dLnB54qaLX', 'Africa', ['TOTO'], 'ebd6d20c0082524244ef83df')),
  ('pop', _song('4LRPiXqCikLlN15c3yImP7', 'As It Was', ['Harry Styles'], 'b46f74097655d7f353caab14')),
  ('rock', _song('3n3Ppam7vgaVa1iaRUc9Lp', 'Mr. Brightside', ['The Killers'], '9c284a6855f4945dc5a3cd73')),
  ('classics', _song('6dGnYIeXmHdcikdzNNDMm2', 'Here Comes The Sun', ['The Beatles'], 'dc30583ba717007b00cceb25')),
  ('pop', _song('6habFhsOp2NvshLv26DqMb', 'Despacito', ['Luis Fonsi', 'Daddy Yankee'], 'ef0d4234e1a645740f77d59c')),
  ('rock', _song('60a0Rd6pjrkxjPbaKzXjfq', 'In the End', ['Linkin Park'], 'e2f039481babe23658fc719a')),
  ('classics', _song('40riOy7x9W7GXjyGp4pjAv', 'Hotel California', ['Eagles'], '4637341b9f507521afa9a778')),
  ('classics', _song('63T7DJ1AFDD6Bn8VzG6JE8', 'Paint It, Black', ['The Rolling Stones'], 'bad7062c3fd2f2d037989694')),
  ('pop', _song('4cOdK2wGLETKBW3PvgPWqT', 'Never Gonna Give You Up', ['Rick Astley'], 'baf89eb11ec7c657805d2da0')),
];
