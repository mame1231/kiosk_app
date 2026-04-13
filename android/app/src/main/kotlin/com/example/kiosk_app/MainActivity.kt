package com.example.kiosk_app

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothSocket
import android.net.Uri
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.OutputStream
import java.util.UUID

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.example.kiosk_app/printer"
    private val TAG = "PrinterDebug"
    private val PRINTER_UUID = UUID.fromString("00001101-0000-1000-8000-00805F9B34FB")

    // QRから飛ばすGASのURL
    private val GAS_URL =
        "https://script.google.com/macros/s/AKfycbyp4d_P7JnDak1UyNaPZ2-Mf_847LiUgmlkMs34-toOnGr7Nbnv1RnQ1SgZoMovP7Y4/exec"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        Log.d(TAG, "=== MethodChannel登録開始 ===")

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                Log.d(TAG, "MethodChannel呼び出し: ${call.method}")

                when (call.method) {
                    "printQRCode" -> {
                        val satisfaction = call.argument<String>("satisfaction") ?: ""
                        val sessionId = call.argument<String>("sessionId") ?: ""

                        Log.d(TAG, "印刷開始: satisfaction=$satisfaction, sessionId=$sessionId")

                        try {
                            printQrReceipt(satisfaction, sessionId)
                            result.success(true)
                            Log.d(TAG, "印刷成功")
                        } catch (e: Exception) {
                            Log.e(TAG, "印刷エラー", e)
                            result.error("PRINT_ERROR", e.message, null)
                        }
                    }

                    else -> {
                        Log.w(TAG, "未知のメソッド: ${call.method}")
                        result.notImplemented()
                    }
                }
            }

        Log.d(TAG, "=== MethodChannel登録完了 ===")
    }

    private fun printQrReceipt(satisfaction: String, sessionId: String) {
        val printerMacAddress = "00:11:62:4F:82:D4"
        Log.d(TAG, "Bluetooth接続開始: $printerMacAddress")

        val bluetoothAdapter = BluetoothAdapter.getDefaultAdapter()
            ?: throw Exception("Bluetoothがサポートされていません")

        if (sessionId.isBlank()) {
            throw Exception("sessionId が空です")
        }

        val device: BluetoothDevice = bluetoothAdapter.getRemoteDevice(printerMacAddress)
        var socket: BluetoothSocket? = null
        var outputStream: OutputStream? = null

        try {
            Log.d(TAG, "ソケット作成中...")
            socket = device.createRfcommSocketToServiceRecord(PRINTER_UUID)

            Log.d(TAG, "接続中...")
            socket.connect()
            Log.d(TAG, "接続成功")

            outputStream = socket.outputStream
            printEscPos(outputStream, satisfaction, sessionId)

            Log.d(TAG, "印刷コマンド送信完了")
        } catch (e: Exception) {
            Log.e(TAG, "Bluetooth接続エラー", e)
            throw e
        } finally {
            try {
                outputStream?.close()
                socket?.close()
                Log.d(TAG, "接続クローズ完了")
            } catch (e: Exception) {
                Log.e(TAG, "クローズエラー", e)
            }
        }
    }

    private fun printEscPos(outputStream: OutputStream, satisfaction: String, sessionId: String) {
        // 初期化
        outputStream.write(byteArrayOf(0x1B, 0x40))
        Thread.sleep(100)

        // 文字コード設定
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x74, 0x08))
        Thread.sleep(50)

        // 中央寄せ
        outputStream.write(byteArrayOf(0x1B, 0x61, 0x01))

        val message =
            "以下のQRよりコメント記載を\nお願いします。\nアンケート完了画面を\n受付にお見せください。\n\n"
        outputStream.write(message.toByteArray(charset("Shift_JIS")))

        val sValue = when (satisfaction.trim()) {
            "大変満足" -> "1"
            "満足" -> "2"
            "普通" -> "3"
            "不満" -> "4"
            else -> "2"
        }

        // 安全にURL生成
        val qrUrl = Uri.parse(GAS_URL.trim())
            .buildUpon()
            .appendQueryParameter("s", sValue)
            .appendQueryParameter("uuid", sessionId.trim())
            .build()
            .toString()

        Log.d(TAG, "QRに埋めるURL: $qrUrl")

        outputStream.write(byteArrayOf(0x1B, 0x61, 0x01))
        outputStream.write("\n\n\n".toByteArray())
        printStarQRCode(outputStream, qrUrl)
        outputStream.write("\n\n\n".toByteArray())

        // 左寄せに戻す
        outputStream.write(byteArrayOf(0x1B, 0x61, 0x00))

        val now = java.util.Calendar.getInstance()
        val year = now.get(java.util.Calendar.YEAR)
        val month = now.get(java.util.Calendar.MONTH) + 1
        val day = now.get(java.util.Calendar.DAY_OF_MONTH)
        val dateText = "${year}年${month}月${day}日\n\n"
        outputStream.write(dateText.toByteArray(charset("Shift_JIS")))

        val notice = "※QRは当日のみ有効です\n\n"
        outputStream.write(notice.toByteArray(charset("Shift_JIS")))

        outputStream.write("\n".toByteArray())
        outputStream.write(byteArrayOf(0x1B, 0x64, 0x02)) // 2行送り
        outputStream.flush()
        Thread.sleep(500)
    }

    private fun printStarQRCode(outputStream: OutputStream, data: String) {
        Log.d(TAG, "QRコード生成開始: データ=$data")

        val qrData = data.toByteArray(Charsets.UTF_8)
        val dataLength = qrData.size

        // モデル設定
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x79, 0x53, 0x30, 0x02))

        // サイズ設定
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x79, 0x53, 0x32, 0x08))

        // エラー訂正レベルM
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x79, 0x53, 0x31, 0x01))

        val dL = (dataLength and 0xFF).toByte()
        val dH = ((dataLength shr 8) and 0xFF).toByte()

        // データ格納
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x79, 0x44, 0x31, 0x00, dL, dH))
        outputStream.write(qrData)

        // 印刷
        outputStream.write(byteArrayOf(0x1B, 0x1D, 0x79, 0x50))
        Log.d(TAG, "QR印刷コマンド送信完了")

        Thread.sleep(300)
    }
}