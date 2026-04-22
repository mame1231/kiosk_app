import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter_star_prnt/flutter_star_prnt.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../config.dart';

class PrinterService {
  static Future<void> printQrReceipt(
    String satisfaction,
    String formUrl,
  ) async {
    await Permission.bluetoothConnect.request();
    await Permission.bluetoothScan.request();

    final List<PortInfo> portList =
        await StarPrnt.portDiscovery(StarPortType.Bluetooth);

    if (portList.isEmpty) throw Exception('Bluetoothプリンターが見つかりません');

    final PortInfo port = portList.first;
    final String portName = port.portName!;
    final String emulation =
        StarMicronicsUtilities.detectEmulation(modelName: port.modelName)
                ?.emulation ??
            'StarPRNT';

    // QRコードをDartで画像生成
    final Uint8List qrBytes = await _generateQrBytes(formUrl);

    final PrintCommands commands = PrintCommands();

    final now = DateTime.now();
    final dateText = '${now.year}年${now.month}月${now.day}日';

    final Uint8List headerBytes = await _renderTextToBytes(
      kReceiptHeader,
      fontSize: 40,
      bold: true,
    );
    final Uint8List footerBytes = await _renderTextToBytes(
      '$dateText\n$kReceiptDateNote',
      fontSize: 36,
      bold: false,
    );

    commands.appendBitmapByte(
      byteData: headerBytes,
      bothScale: true,
      width: 576,
      alignment: StarAlignmentPosition.Center,
    );

    commands.appendBitmapByte(
      byteData: qrBytes,
      bothScale: true,
      width: 400,
      alignment: StarAlignmentPosition.Center,
    );

    commands.appendBitmapByte(
      byteData: footerBytes,
      bothScale: true,
      width: 576,
      alignment: StarAlignmentPosition.Center,
    );

    commands.push({'append': '\n'});
    commands.appendCutPaper(StarCutPaperAction.PartialCutWithFeed);

    await StarPrnt.sendCommands(
      portName: portName,
      emulation: emulation,
      printCommands: commands,
    );
  }

  static Future<Uint8List> _renderTextToBytes(
    String text, {
    double fontSize = 36,
    bool bold = false,
  }) async {
    const double canvasWidth = 576;
    final ui.ParagraphBuilder builder = ui.ParagraphBuilder(
      ui.ParagraphStyle(
        textAlign: TextAlign.center,
        fontSize: fontSize,
        fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      ),
    )
      ..pushStyle(ui.TextStyle(color: const Color(0xFF000000)))
      ..addText(text);

    final ui.Paragraph paragraph = builder.build()
      ..layout(const ui.ParagraphConstraints(width: canvasWidth));

    final double height = paragraph.height + fontSize;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);

    canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    canvas.drawParagraph(paragraph, Offset(0, fontSize / 2));

    final ui.Image image =
        await recorder.endRecording().toImage(canvasWidth.toInt(), height.toInt());
    final ByteData? byteData =
        await image.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  static Future<Uint8List> _generateQrBytes(String data) async {
    const double qrSize = 420;
    const double padding = 24;

    final painter = QrPainter(
      data: data,
      version: QrVersions.auto,
      errorCorrectionLevel: QrErrorCorrectLevel.M,
      gapless: true,
    );

    final ui.Image qrImage = await painter.toImage(qrSize);

    final double totalSize = qrSize + padding * 2;
    final ui.PictureRecorder recorder = ui.PictureRecorder();
    final Canvas canvas = Canvas(recorder);
    canvas.drawColor(const Color(0xFFFFFFFF), BlendMode.src);
    canvas.drawImage(qrImage, Offset(padding, padding), Paint());

    final ui.Image paddedImage = await recorder
        .endRecording()
        .toImage(totalSize.toInt(), totalSize.toInt());
    final ByteData? byteData =
        await paddedImage.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }
}
