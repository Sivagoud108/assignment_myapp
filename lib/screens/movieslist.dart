import 'package:assignment/helper/vollyhelper.dart';
import 'package:assignment/screens/moviedetails.dart';
import 'package:flutter/material.dart';

class MovieListPage extends StatefulWidget {
  const MovieListPage({super.key});

  @override
  State<MovieListPage> createState() => _MovieListPageState();
}

class _MovieListPageState extends State<MovieListPage> {
  bool isLoading = false;
  List<dynamic> movies = [];
  bool hasError = false;

  // TMDB Image Base URL
  static const String posterBaseUrl = 'https://image.tmdb.org/t/p/w200';

  @override
  void initState() {
    super.initState();
    _fetchMovieList();
  }

  Future<void> _fetchMovieList() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    final url =
        'https://api.themoviedb.org/3/movie/now_playing?language=en-US&api_key=6cc78af282d81b65743f062514710075';

    try {
      VolleyHelper.instance.makeGetRequest(
        endpoint: url,
        headers: {},
        callback: (result, error) async {
          if (!mounted) return;

          setState(() {
            isLoading = false;
          });

          if (error != null || result == null) {
            setState(() {
              hasError = true;
            });
            _showError(error ?? "Failed to load movies");
            return;
          }

          setState(() {
            movies = result['results'] ?? [];
          });
        },
      );
    } catch (e) {
      setState(() {
        isLoading = false;
        hasError = true;
      });
      _showError(e.toString());
    }
  }

  String getPosterUrl(String? posterPath) {
    if (posterPath == null || posterPath.isEmpty) {
      return 'https://via.placeholder.com/200x300?text=No+Poster';
    }
    return '$posterBaseUrl$posterPath';
  }

  String formatDate(String? date) {
    if (date == null || date.isEmpty) return 'Date unknown';
    final parts = date.split('-');
    if (parts.length != 3) return date;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Now Playing Movies'),
        backgroundColor: const Color(0xFF4A4080),
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('Loading movies...'),
          ],
        ),
      );
    }

    if (hasError) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            const Text('Failed to load movies'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _fetchMovieList,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A4080),
                foregroundColor: Colors.white,
              ),
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (movies.isEmpty) {
      return const Center(child: Text('No movies available'));
    }

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: movies.length,
      itemBuilder: (context, index) {
        final movie = movies[index];
        return _buildMovieCard(movie);
      },
    );
  }

  Widget _buildMovieCard(dynamic movie) {
    final String title = movie['title'] ?? 'Unknown Title';
    final String? posterPath = movie['poster_path'];
    final String? releaseDate = movie['release_date'];

    return GestureDetector(
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => MovieDetailPage(movieId: movie['id']),
          ),
        ).then((_) => _fetchMovieList()); // Refresh on return
      },
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Material(
            color: Colors.white,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Poster Image
                Expanded(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        getPosterUrl(posterPath),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade300,
                            child: const Icon(
                              Icons.broken_image,
                              size: 50,
                              color: Colors.grey,
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
                // Movie Info
                Padding(
                  padding: const EdgeInsets.all(8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (releaseDate != null && releaseDate.isNotEmpty)
                        Row(
                          children: [
                            const Icon(
                              Icons.calendar_today,
                              size: 12,
                              color: Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              formatDate(releaseDate),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }
}
