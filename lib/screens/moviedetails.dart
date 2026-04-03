import 'package:flutter/material.dart';
import 'package:assignment/helper/vollyhelper.dart';

class MovieDetailPage extends StatefulWidget {
  final int movieId;

  const MovieDetailPage({super.key, required this.movieId});

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  bool isLoading = false;
  Map<String, dynamic>? movieDetails;
  bool hasError = false;

  static const String posterBaseUrl = 'https://image.tmdb.org/t/p/w500';
  static const String backdropBaseUrl = 'https://image.tmdb.org/t/p/original';

  @override
  void initState() {
    super.initState();
    _fetchMovieDetails();
  }

  Future<void> _fetchMovieDetails() async {
    setState(() {
      isLoading = true;
      hasError = false;
    });

    final url =
        'https://api.themoviedb.org/3/movie/${widget.movieId}?language=en-US&api_key=6cc78af282d81b65743f062514710075';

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
            _showError(error ?? "Failed to load movie details");
            return;
          }

          setState(() {
            movieDetails = result;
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
      return 'https://via.placeholder.com/500x750?text=No+Poster+Available';
    }
    return '$posterBaseUrl$posterPath';
  }

  String getBackdropUrl(String? backdropPath) {
    if (backdropPath == null || backdropPath.isEmpty) {
      return getPosterUrl(movieDetails?['poster_path']);
    }
    return '$backdropBaseUrl$backdropPath';
  }

  String formatDate(String? date) {
    if (date == null || date.isEmpty) return 'Release date not available';
    final parts = date.split('-');
    if (parts.length != 3) return date;
    return '${parts[2]}/${parts[1]}/${parts[0]}';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 16),
              Text('Loading movie details...'),
            ],
          ),
        ),
      );
    }

    if (movieDetails == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Movie Details'),
          backgroundColor: const Color(0xFF4A4080),
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, size: 64, color: Colors.red),
              const SizedBox(height: 16),
              const Text('Failed to load movie details'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _fetchMovieDetails,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4A4080),
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final movie = movieDetails!;
    final title = movie['title'] ?? movie['original_title'] ?? 'Unknown Title';
    final posterPath = movie['poster_path'] as String?;
    final backdropPath = movie['backdrop_path'] as String?;
    final releaseDate = movie['release_date'] as String?;
    final originalLanguage = movie['original_language'] as String?;
    final originalTitle = movie['original_title'] as String?;
    final overview = movie['overview'] as String?;
    final voteAverage = movie['vote_average']?.toDouble();
    final voteCount = movie['vote_count'];
    final runtime = movie['runtime'];
    final genres = movie['genres'] as List?;

    return SafeArea(
      child: SafeArea(
        child: Scaffold(
          body: CustomScrollView(
            slivers: [
              // App Bar with backdrop image
              SliverAppBar(
                expandedHeight: 400,
                pinned: true,
                backgroundColor: const Color(0xFF4A4080),
                foregroundColor: Colors.white,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () => Navigator.pop(context),
                ),

                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Backdrop Image
                      Image.network(
                        getBackdropUrl(backdropPath ?? posterPath),
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return Container(
                            color: Colors.grey.shade800,
                            child: const Center(
                              child: Icon(
                                Icons.image_not_supported,
                                size: 64,
                                color: Colors.white54,
                              ),
                            ),
                          );
                        },
                      ),
                      // Gradient overlay
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity(0.7),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // Movie Details Content
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Poster and Title Row
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Poster Image
                          GestureDetector(
                            onTap: () => _showFullScreenPoster(posterPath),
                            child: Container(
                              width: 120,
                              height: 180,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withOpacity(0.2),
                                    blurRadius: 8,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(12),
                                child: Image.network(
                                  getPosterUrl(posterPath),
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) {
                                    return Container(
                                      color: Colors.grey.shade300,
                                      child: const Center(
                                        child: Icon(
                                          Icons.broken_image,
                                          size: 40,
                                          color: Colors.grey,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),

                          // Title and Info
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  title,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF4A4080),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                if (voteAverage != null)
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.star,
                                        size: 16,
                                        color: Colors.amber,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        voteAverage.toStringAsFixed(1),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      if (voteCount != null)
                                        Text(
                                          ' ($voteCount votes)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                    ],
                                  ),
                                const SizedBox(height: 4),
                                if (releaseDate != null &&
                                    releaseDate.isNotEmpty)
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.calendar_today,
                                        size: 14,
                                        color: Colors.grey,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        formatDate(releaseDate),
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                if (runtime != null)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.access_time,
                                          size: 14,
                                          color: Colors.grey,
                                        ),
                                        const SizedBox(width: 4),
                                        Text(
                                          '$runtime minutes',
                                          style: TextStyle(
                                            fontSize: 14,
                                            color: Colors.grey.shade600,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 24),

                      // Overview
                      if (overview != null && overview.isNotEmpty)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Overview',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4A4080),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              overview,
                              style: const TextStyle(fontSize: 14, height: 1.5),
                            ),
                          ],
                        ),

                      const SizedBox(height: 24),

                      // Additional Info Card
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              const Color(0xFF4A4080).withOpacity(0.1),
                              const Color(0xFF6A5ACD).withOpacity(0.05),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Additional Information',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF4A4080),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (genres != null && genres.isNotEmpty)
                              _buildInfoRow(
                                'Genres',
                                genres.map((g) => g['name']).join(', '),
                              ),
                            if (originalLanguage != null)
                              _buildInfoRow(
                                'Original Language',
                                originalLanguage.toUpperCase(),
                              ),
                            if (originalTitle != null && originalTitle != title)
                              _buildInfoRow('Original Title', originalTitle),
                            if (movie['adult'] != null)
                              _buildInfoRow(
                                'Content Rating',
                                movie['adult'] == true
                                    ? 'Adult'
                                    : 'General Audience',
                              ),
                            if (movie['status'] != null)
                              _buildInfoRow('Status', movie['status']),
                          ],
                        ),
                      ),

                      const SizedBox(height: 24),

                      // Action Buttons
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => Navigator.pop(context),
                              icon: const Icon(Icons.arrow_back),
                              label: const Text('Go Back'),
                              style: OutlinedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                side: const BorderSide(
                                  color: Color(0xFF4A4080),
                                ),
                                foregroundColor: const Color(0xFF4A4080),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () {
                                _showFullScreenPoster(posterPath);
                              },
                              icon: const Icon(Icons.image),
                              label: const Text('View Poster'),
                              style: ElevatedButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 12,
                                ),
                                backgroundColor: const Color(0xFF4A4080),
                                foregroundColor: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  void _showFullScreenPoster(String? posterPath) {
    if (posterPath == null || posterPath.isEmpty) {
      _showError('No poster available');
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          backgroundColor: Colors.black,
          insetPadding: EdgeInsets.zero,
          child: Stack(
            children: [
              InteractiveViewer(
                minScale: 0.5,
                maxScale: 4.0,
                child: Image.network(
                  'https://image.tmdb.org/t/p/original$posterPath',
                  fit: BoxFit.contain,
                  width: double.infinity,
                  height: double.infinity,
                  errorBuilder: (context, error, stackTrace) {
                    return const Center(
                      child: Text(
                        'Failed to load poster',
                        style: TextStyle(color: Colors.white),
                      ),
                    );
                  },
                ),
              ),
              Positioned(
                top: 40,
                right: 20,
                child: IconButton(
                  icon: const Icon(Icons.close, color: Colors.white, size: 30),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        );
      },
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
