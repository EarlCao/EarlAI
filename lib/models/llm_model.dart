class LlmModel {
  const LlmModel({
    required this.id,
    required this.name,
    required this.description,
    required this.url,
    required this.fileName,
    required this.fileSizeBytes,
    required this.quantization,
    required this.ramRequirementGb,
    this.localPath,
    this.downloadedAt,
  });

  final String id;
  final String name;
  final String description;
  final String url;
  final String fileName;
  final int fileSizeBytes;
  final String quantization;
  final double ramRequirementGb;
  final String? localPath;
  final DateTime? downloadedAt;

  bool get isDownloaded => localPath != null;

  String get prettySizeGb =>
      '${(fileSizeBytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';

  LlmModel copyWith({
    String? localPath,
    DateTime? downloadedAt,
  }) {
    return LlmModel(
      id: id,
      name: name,
      description: description,
      url: url,
      fileName: fileName,
      fileSizeBytes: fileSizeBytes,
      quantization: quantization,
      ramRequirementGb: ramRequirementGb,
      localPath: localPath,
      downloadedAt: downloadedAt,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'url': url,
      'fileName': fileName,
      'fileSizeBytes': fileSizeBytes,
      'quantization': quantization,
      'ramRequirementGb': ramRequirementGb,
      'localPath': localPath,
      'downloadedAt': downloadedAt?.toIso8601String(),
    };
  }

  factory LlmModel.fromMap(Map map) {
    return LlmModel(
      id: map['id'] as String,
      name: map['name'] as String,
      description: map['description'] as String,
      url: map['url'] as String,
      fileName: map['fileName'] as String,
      fileSizeBytes: map['fileSizeBytes'] as int,
      quantization: map['quantization'] as String,
      ramRequirementGb: (map['ramRequirementGb'] as num).toDouble(),
      localPath: map['localPath'] as String?,
      downloadedAt: map['downloadedAt'] != null
          ? DateTime.tryParse(map['downloadedAt'] as String)
          : null,
    );
  }
}
