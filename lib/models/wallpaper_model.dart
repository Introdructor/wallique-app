
class Wallpaper {
  final String author;
  final String name;
  final String url;
  final String collections;
  final String thumbnail;

  Wallpaper({
    required this.author,
    required this.name,
    required this.url,
    required this.collections,
    required this.thumbnail,
  });

  factory Wallpaper.fromJson(Map<String, dynamic> json) {
    return Wallpaper(
      author: json['author'],
      name: json['name'],
      url: json['url'],
      collections: json['collections'],
      thumbnail: json['thumbnail'] ?? json['url'],
    );
  }
}