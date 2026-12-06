import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';
import '../../data/database/app_database.dart';

const _uuid = Uuid();

enum LabelTargetModule { fornada, perda, industrial }

enum LabelFormatType { scaleFormatA, eanFormatB, textMatch, unknown }

class ScannedLabelItem {
  final String id;
  final String? imagePath;
  final String sourceLabel;
  final String rawExtractedText;
  final String? detectedCode;
  final LabelFormatType formatType;
  final Product? matchedProduct;
  final List<Product> candidateProducts;
  final IndustrialBread? matchedIndustrial;
  final String? customIndustrialName;
  final String? customIndustrialBrand;
  final LabelTargetModule targetModule;
  final int quantity;
  final String? detectedExpiryIso; // DV YYYY-MM-DD
  final String? detectedWeightGrams;
  final bool confirmed;

  const ScannedLabelItem({
    required this.id,
    this.imagePath,
    required this.sourceLabel,
    required this.rawExtractedText,
    this.detectedCode,
    required this.formatType,
    this.matchedProduct,
    this.candidateProducts = const [],
    this.matchedIndustrial,
    this.customIndustrialName,
    this.customIndustrialBrand,
    required this.targetModule,
    this.quantity = 1,
    this.detectedExpiryIso,
    this.detectedWeightGrams,
    this.confirmed = false,
  });

  bool get isReadyToCommit {
    if (confirmed) return false;
    if (targetModule == LabelTargetModule.industrial) {
      return matchedIndustrial != null ||
          (detectedCode != null && detectedCode!.isNotEmpty) ||
          (customIndustrialName != null && customIndustrialName!.trim().isNotEmpty);
    }
    return matchedProduct != null;
  }

  ScannedLabelItem copyWith({
    Product? matchedProduct,
    bool clearProduct = false,
    String? customIndustrialName,
    String? customIndustrialBrand,
    LabelTargetModule? targetModule,
    int? quantity,
    String? detectedExpiryIso,
    bool? confirmed,
  }) {
    return ScannedLabelItem(
      id: id,
      imagePath: imagePath,
      sourceLabel: sourceLabel,
      rawExtractedText: rawExtractedText,
      detectedCode: detectedCode,
      formatType: formatType,
      matchedProduct: clearProduct ? null : (matchedProduct ?? this.matchedProduct),
      candidateProducts: candidateProducts,
      matchedIndustrial: matchedIndustrial,
      customIndustrialName: customIndustrialName ?? this.customIndustrialName,
      customIndustrialBrand: customIndustrialBrand ?? this.customIndustrialBrand,
      targetModule: targetModule ?? this.targetModule,
      quantity: quantity ?? this.quantity,
      detectedExpiryIso: detectedExpiryIso ?? this.detectedExpiryIso,
      detectedWeightGrams: detectedWeightGrams,
      confirmed: confirmed ?? this.confirmed,
    );
  }
}

final labelScannerServiceProvider = Provider<LabelScannerService>((ref) => LabelScannerService());

class LabelScannerService {
  /// Processa uma foto de etiqueta usando Windows OCR nativo offline + nome do arquivo
  Future<ScannedLabelItem> analyzeImageFile({
    required String imagePath,
    required List<Product> products,
    required List<IndustrialBread> industrialBreads,
    LabelTargetModule defaultTarget = LabelTargetModule.fornada,
    int initialQuantity = 1,
  }) async {
    final fileName = p.basenameWithoutExtension(imagePath);
    final ocrText = await _runWindowsOfflineOcr(imagePath);
    final combinedText = '$ocrText\n$fileName'.trim();

    return parseRawText(
      rawText: combinedText,
      sourceLabel: p.basename(imagePath),
      imagePath: imagePath,
      products: products,
      industrialBreads: industrialBreads,
      defaultTarget: defaultTarget,
      initialQuantity: initialQuantity,
    );
  }

  /// Faz parsing offline de texto/código (Formato A balança 2..., Formato B EAN-13 ou Código Balança)
  /// Também aceita sufixo de quantidade como "7891234567890 x 5" ou "7891234567890*5"
  ScannedLabelItem parseRawText({
    required String rawText,
    required String sourceLabel,
    String? imagePath,
    required List<Product> products,
    required List<IndustrialBread> industrialBreads,
    LabelTargetModule defaultTarget = LabelTargetModule.fornada,
    int initialQuantity = 1,
  }) {
    int parsedQty = initialQuantity.clamp(1, 9999);
    String workingText = rawText;

    // Detecta quantidade inline tipo "7891234567890 x 6" ou "7891234567890*6"
    final qtySuffix = RegExp(r'\s*[xX\*]\s*(\d{1,4})\s*$').firstMatch(workingText.trim());
    if (qtySuffix != null) {
      parsedQty = (int.tryParse(qtySuffix.group(1)!) ?? parsedQty).clamp(1, 9999);
      workingText = workingText.trim().substring(0, qtySuffix.start).trim();
    }

    final activeProducts = products.where((p) => p.isActive).toList();
    final digitsTokens = RegExp(r'\d{5,14}').allMatches(workingText).map((m) => m.group(0)!).toList();

    String? detectedCode;
    LabelFormatType formatType = LabelFormatType.unknown;
    List<Product> candidates = [];
    IndustrialBread? matchedIndustrial;
    String? weightGrams;

    // 1. Formato A (Etiqueta de Balança DIA: 13 dígitos começando com '2')
    for (final token in digitsTokens) {
      if (token.length == 13 && token.startsWith('2')) {
        for (final prod in activeProducts) {
          if (prod.scaleCode.isNotEmpty && token.substring(1, 8).contains(prod.scaleCode)) {
            candidates.add(prod);
          }
        }
        if (candidates.isNotEmpty) {
          detectedCode = token;
          formatType = LabelFormatType.scaleFormatA;
          final wRaw = int.tryParse(token.substring(7, 12));
          if (wRaw != null && wRaw > 0 && wRaw < 5000) {
            weightGrams = '${wRaw}g';
          }
          break;
        }
      }
    }

    // 2. Formato B (EAN-13 / Código de Barras exato em Produtos ou Pães Industriais)
    if (candidates.isEmpty) {
      for (final token in digitsTokens) {
        if (token.length >= 8) {
          final byBarcode = activeProducts.where((p) => p.barcode == token).toList();
          if (byBarcode.isNotEmpty) {
            candidates = byBarcode;
            detectedCode = token;
            formatType = LabelFormatType.eanFormatB;
            break;
          }
          for (final ib in industrialBreads) {
            if (ib.barcode == token) {
              matchedIndustrial = ib;
              detectedCode = token;
              formatType = LabelFormatType.eanFormatB;
              break;
            }
          }
          if (matchedIndustrial != null) break;
        }
      }
    }

    // 3. Código de Balança direto (ex: 412360)
    if (candidates.isEmpty && matchedIndustrial == null) {
      for (final token in digitsTokens) {
        final byScale = activeProducts.where((p) => p.scaleCode == token).toList();
        if (byScale.isNotEmpty) {
          candidates = byScale;
          detectedCode = token;
          formatType = LabelFormatType.scaleFormatA;
          break;
        }
      }
    }

    // 4. Fallback: correspondência por nome do produto no texto OCR
    if (candidates.isEmpty && matchedIndustrial == null && workingText.trim().length >= 4) {
      final lowerText = workingText.toLowerCase();
      for (final prod in activeProducts) {
        if (lowerText.contains(prod.name.toLowerCase())) {
          candidates.add(prod);
        }
      }
      if (candidates.isNotEmpty) {
        formatType = LabelFormatType.textMatch;
        detectedCode = candidates.first.scaleCode;
      }
    }

    // Se ainda não encontrou no catálogo mas há EAN >= 8 dígitos e destino é Industrial, marca como Formato B
    if (formatType == LabelFormatType.unknown &&
        digitsTokens.isNotEmpty &&
        digitsTokens.first.length >= 8) {
      detectedCode = digitsTokens.first;
      formatType = LabelFormatType.eanFormatB;
    }

    // 5. Extrai data de validade (DV) no formato DD/MM/AAAA ou DD/MM/AA se presente
    String? detectedExpiryIso;
    final dateMatch = RegExp(r'\b(\d{2})/(\d{2})/(\d{2,4})\b').firstMatch(workingText);
    if (dateMatch != null) {
      final d = int.tryParse(dateMatch.group(1)!);
      final m = int.tryParse(dateMatch.group(2)!);
      var y = int.tryParse(dateMatch.group(3)!);
      if (d != null && m != null && y != null && d >= 1 && d <= 31 && m >= 1 && m <= 12) {
        if (y < 100) y += 2000;
        detectedExpiryIso =
            '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
      }
    }

    final resolvedTarget = matchedIndustrial != null ? LabelTargetModule.industrial : defaultTarget;

    return ScannedLabelItem(
      id: _uuid.v4(),
      imagePath: imagePath,
      sourceLabel: sourceLabel,
      rawExtractedText: workingText,
      detectedCode: detectedCode ?? (digitsTokens.isNotEmpty ? digitsTokens.first : null),
      formatType: formatType,
      matchedProduct: candidates.isNotEmpty ? candidates.first : null,
      candidateProducts: candidates,
      matchedIndustrial: matchedIndustrial,
      customIndustrialName: matchedIndustrial?.name,
      customIndustrialBrand: matchedIndustrial?.brand,
      targetModule: resolvedTarget,
      quantity: parsedQty,
      detectedExpiryIso: detectedExpiryIso ?? matchedIndustrial?.expiryDate,
      detectedWeightGrams: weightGrams,
    );
  }

  /// OCR offline nativo do Windows 10/11 (Windows.Media.Ocr)
  Future<String> _runWindowsOfflineOcr(String imagePath) async {
    if (!Platform.isWindows) return '';
    try {
      final escapedPath = imagePath.replaceAll("'", "''");
      final psScript = '''
\$ErrorActionPreference = 'SilentlyContinue'
Add-Type -AssemblyName System.Runtime.WindowsRuntime
\$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
\$null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics.Imaging, ContentType = WindowsRuntime]
\$null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
\$asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { \$_.Name -eq 'AsTask' -and \$_.GetParameters().Count -eq 1 -and \$_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
function Await(\$WinRtTask, \$ResultType) {
  \$asTask = \$asTaskGeneric.MakeGenericMethod(\$ResultType)
  \$netTask = \$asTask.Invoke(\$null, @(\$WinRtTask))
  \$netTask.Wait(-1) | Out-Null
  \$netTask.Result
}
\$file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync('$escapedPath')) ([Windows.Storage.StorageFile])
\$stream = Await (\$file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
\$decoder = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync(\$stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
\$bitmap = Await (\$decoder.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
\$engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
if (\$engine -ne \$null) {
  \$result = Await (\$engine.RecognizeAsync(\$bitmap)) ([Windows.Media.Ocr.OcrResult])
  Write-Output \$result.Text
}
''';

      final proc = await Process.run(
        'powershell',
        ['-NoProfile', '-NonInteractive', '-Command', psScript],
      ).timeout(const Duration(seconds: 8));

      if (proc.exitCode == 0) {
        return (proc.stdout ?? '').toString().trim();
      }
      return '';
    } catch (_) {
      return '';
    }
  }
}