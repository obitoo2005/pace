package app.pace.pace

import android.util.Base64
import java.io.DataInputStream
import java.io.DataOutputStream
import java.net.Inet4Address
import java.net.NetworkInterface
import java.net.ServerSocket
import java.net.Socket
import java.security.SecureRandom
import javax.crypto.Cipher
import javax.crypto.spec.GCMParameterSpec
import javax.crypto.spec.SecretKeySpec

/**
 * Zero-knowledge peer-to-peer local Wi-Fi sync over a direct TCP socket
 * encrypted with an ephemeral 256-bit AES-GCM key carried in the QR code.
 * Zero cloud, zero accounts, zero external servers.
 */
object PaceLanSyncServer {

    private var serverSocket: ServerSocket? = null
    private var serverThread: Thread? = null
    @Volatile
    private var running = false

    fun getLocalIpv4(): String {
        return try {
            val interfaces = NetworkInterface.getNetworkInterfaces()
            while (interfaces.hasMoreElements()) {
                val nif = interfaces.nextElement()
                if (!nif.isUp || nif.isLoopback) continue
                val addrs = nif.inetAddresses
                while (addrs.hasMoreElements()) {
                    val addr = addrs.nextElement()
                    if (addr is Inet4Address && !addr.isLoopbackAddress) {
                        val host = addr.hostAddress ?: continue
                        if (host.startsWith("192.168.") ||
                            host.startsWith("10.") ||
                            host.startsWith("172.")
                        ) {
                            return host
                        }
                    }
                }
            }
            "127.0.0.1"
        } catch (_: Exception) {
            "127.0.0.1"
        }
    }

    fun startHost(
        localJson: String,
        onClientPayload: (String) -> Unit
    ): Map<String, Any> {
        stopHost()
        val keyBytes = ByteArray(32).also { SecureRandom().nextBytes(it) }
        val keyB64 = Base64.encodeToString(keyBytes, Base64.URL_SAFE or Base64.NO_WRAP)
        val socket = ServerSocket(0)
        val port = socket.localPort
        val ip = getLocalIpv4()
        serverSocket = socket
        running = true

        serverThread = Thread {
            while (running) {
                try {
                    val client = socket.accept()
                    client.soTimeout = 10_000
                    DataInputStream(client.getInputStream()).use { input ->
                        DataOutputStream(client.getOutputStream()).use { output ->
                            val len = input.readInt()
                            if (len in 1..(16 * 1024 * 1024)) {
                                val encClient = ByteArray(len)
                                input.readFully(encClient)
                                val plainClient = decryptRaw(encClient, keyBytes)
                                onClientPayload(plainClient)
                            }
                            val encHost = encryptRaw(localJson, keyBytes)
                            output.writeInt(encHost.size)
                            output.write(encHost)
                            output.flush()
                        }
                    }
                    client.close()
                } catch (_: Exception) {
                    if (!running) break
                }
            }
        }.also { it.isDaemon = true; it.start() }

        return mapOf(
            "ip" to ip,
            "port" to port,
            "pairingUri" to "pace-sync://$ip:$port/$keyB64"
        )
    }

    fun stopHost() {
        running = false
        try {
            serverSocket?.close()
        } catch (_: Exception) {}
        serverSocket = null
        serverThread = null
    }

    fun connectClient(pairingUri: String, localJson: String): String {
        val cleaned = pairingUri.trim().removePrefix("pace-sync://")
        val slashIdx = cleaned.indexOf('/')
        if (slashIdx <= 0) throw IllegalArgumentException("Invalid pairing code.")
        val hostPort = cleaned.substring(0, slashIdx)
        val keyB64 = cleaned.substring(slashIdx + 1)
        val colonIdx = hostPort.lastIndexOf(':')
        if (colonIdx <= 0) throw IllegalArgumentException("Invalid host/port.")
        val host = hostPort.substring(0, colonIdx)
        val port = hostPort.substring(colonIdx + 1).toIntOrNull()
            ?: throw IllegalArgumentException("Invalid port.")
        val keyBytes = Base64.decode(keyB64, Base64.URL_SAFE or Base64.NO_WRAP)

        Socket(host, port).use { socket ->
            socket.soTimeout = 10_000
            DataOutputStream(socket.getOutputStream()).use { output ->
                DataInputStream(socket.getInputStream()).use { input ->
                    val encLocal = encryptRaw(localJson, keyBytes)
                    output.writeInt(encLocal.size)
                    output.write(encLocal)
                    output.flush()

                    val len = input.readInt()
                    if (len !in 1..(16 * 1024 * 1024)) {
                        throw IllegalStateException("Invalid sync payload size.")
                    }
                    val encHost = ByteArray(len)
                    input.readFully(encHost)
                    return decryptRaw(encHost, keyBytes)
                }
            }
        }
    }

    private fun encryptRaw(plain: String, keyBytes: ByteArray): ByteArray {
        val iv = ByteArray(12).also { SecureRandom().nextBytes(it) }
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(
            Cipher.ENCRYPT_MODE,
            SecretKeySpec(keyBytes, "AES"),
            GCMParameterSpec(128, iv)
        )
        val ct = cipher.doFinal(plain.toByteArray(Charsets.UTF_8))
        return iv + ct
    }

    private fun decryptRaw(packet: ByteArray, keyBytes: ByteArray): String {
        val iv = packet.copyOfRange(0, 12)
        val ct = packet.copyOfRange(12, packet.size)
        val cipher = Cipher.getInstance("AES/GCM/NoPadding")
        cipher.init(
            Cipher.DECRYPT_MODE,
            SecretKeySpec(keyBytes, "AES"),
            GCMParameterSpec(128, iv)
        )
        return String(cipher.doFinal(ct), Charsets.UTF_8)
    }
}
