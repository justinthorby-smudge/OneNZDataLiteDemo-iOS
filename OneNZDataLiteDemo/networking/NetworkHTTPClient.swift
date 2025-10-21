//
//  NetworkHTTPClient.swift
//  OneNZDataLiteDemo
//
//  Created by Smudge on 29/08/2025.
//

import Foundation
import Network
import os

/// Errors that can occur during HTTP networking operations over satellite/constrained connections
public enum NetworkHTTPError: Error {
    /// The provided URL is invalid or malformed
    case invalidURL
    /// Network connection failed with underlying Network framework error
    case connectionFailed(NWError)
    /// HTTP request succeeded but returned an error status code
    case httpErrorStatus(Int)
    /// Request exceeded the specified timeout duration
    case timeout
    /// Server response could not be parsed as valid HTTP
    case invalidResponse
}

/**
 * NetworkHTTPClient: Satellite-Optimized HTTP Client
 * 
 * A custom HTTP client for compatibility with satellite networks using the Network framework
 */
public final class NetworkHTTPClient {
    
    private nonisolated static let log = Logger(subsystem: "com.smudge.DataLiteDemo", category: "ScoreAPI")
    
    /// Shared singleton instance for app-wide usage
    public static let shared = NetworkHTTPClient()

    /// Private dispatch queue for Network.framework operations
    private let queue = DispatchQueue(label: "NetworkHTTPClient")

    /// Private initializer to enforce singleton pattern
    private init() {}

    /**
     * Perform GET request optimized for satellite networks
     * 
     * - Parameters:
     *   - url: URL to request
     *   - timeout: Maximum wait time (use 30+ seconds for satellite)
     * - Returns: Response data and HTTP response
     * - Throws: NetworkHTTPError for various failure conditions
     */
    public func get(url: URL, timeout: TimeInterval = 30) async throws -> (Data, HTTPURLResponse) {
        Self.log.info("Starting request to \(url)")
        
        guard let host = url.host else {
            Self.log.error("Invalid URL - no host")
            throw NetworkHTTPError.invalidURL
        }

        let useTLS = (url.scheme?.lowercased() == "https")
        let port: NWEndpoint.Port = useTLS ? .https : .http
        let params: NWParameters = useTLS ? .tls : .tcp
        
        // For the request to be able to connect to a satellite network, allow ultra constrained paths
        params.allowUltraConstrainedPaths = true
        
        let endpoint = NWEndpoint.hostPort(host: .name(host, nil), port: port)
        let connection = NWConnection(to: endpoint, using: params)
        
        Self.log.debug("Created connection to \(host)")

        return try await withTaskCancellationHandler(operation: {
            try await withTimeout(seconds: timeout) { [self] in
                try await self.startAndRequest(connection: connection, url: url, host: host)
            }
        }, onCancel: {
            Self.log.debug("Request was cancelled")
            connection.cancel()
        })
    }

    private func startAndRequest(connection: NWConnection, url: URL, host: String) async throws -> (Data, HTTPURLResponse) {
        try await withCheckedThrowingContinuation { cont in
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    Self.log.info("Connection ready")
                    // Build HTTP/1.1 GET request
                    let path = url.path.isEmpty ? "/" : url.path
                    let pathAndQuery = path + (url.query.map { "?\($0)" } ?? "")
                    var request = "GET \(pathAndQuery) HTTP/1.1\r\n"
                    
                    request += "Host: \(host)\r\n"
                    request += "User-Agent: Satellite-Data-iOS/1.0\r\n"
                    request += "Accept: application/json\r\n"
                    request += "Connection: close\r\n\r\n"
                    
                    let requestData = request.data(using: .utf8)!

                    connection.send(content: requestData, completion: .contentProcessed { sendErr in
                        if let sendErr = sendErr {
                            Self.log.error("Send error: \(sendErr)")
                            cont.resume(throwing: NetworkHTTPError.connectionFailed(sendErr))
                        } else {
                            Self.log.info("Request sent successfully")
                        }
                    })

                    self.receiveAll(connection: connection) { result in
                        connection.cancel()
                        switch result {
                        case .failure(let error):
                            Self.log.error("Received error: \(error)")
                            cont.resume(throwing: error)
                        case .success(let buffer):
                            Self.log.debug("Received \(buffer.count) bytes")
                            
                            if let (resp, body) = Self.parseHTTPResponse(buffer, url: url) {
                                Self.log.debug("Parsed HTTP response - status: \(resp.statusCode)")
                                if (200..<300).contains(resp.statusCode) {
                                    cont.resume(returning: (body, resp))
                                } else {
                                    cont.resume(throwing: NetworkHTTPError.httpErrorStatus(resp.statusCode))
                                }
                            } else {
                                Self.log.error("Failed to parse HTTP response")
                                cont.resume(throwing: NetworkHTTPError.invalidResponse)
                            }
                        }
                    }
                case .failed(let error):
                    Self.log.error("Connection failed: \(error)")
                    cont.resume(throwing: NetworkHTTPError.connectionFailed(error))
                case .cancelled:
                    Self.log.debug("Connection cancelled")
                    break
                case .waiting(let error):
                    Self.log.debug("Connection waiting: \(error)")
                    break
                case .preparing:
                    Self.log.debug("Connection preparing")
                    break
                case .setup:
                    Self.log.debug("Connection setup")
                    break
                @unknown default:
                    Self.log.debug("Unknown connection state")
                    break
                }
            }
            connection.start(queue: self.queue)
        }
    }

    private nonisolated func receiveAll(connection: NWConnection, completion: @escaping @Sendable (Result<Data, Error>) -> Void) {
        // Use a simple mutable data accumulator with DispatchQueue for thread safety
        let dataQueue = DispatchQueue(label: "NetworkHTTPClient.receive")
        var buffer = Data()
        
        nonisolated func receiveNext() {
            connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, isComplete, error in
                if let error = error {
                    completion(.failure(NetworkHTTPError.connectionFailed(error)))
                    return
                }
                if let data = data {
                    dataQueue.sync {
                        buffer.append(data)
                    }
                }
                if isComplete {
                    dataQueue.sync {
                        completion(.success(buffer))
                    }
                } else {
                    receiveNext()
                }
            }
        }
        receiveNext()
    }

    private nonisolated static func parseHTTPResponse(_ data: Data, url: URL) -> (HTTPURLResponse, Data)? {
        guard let responseString = String(data: data, encoding: .utf8) else { return nil }
        
        Self.log.debug("Full raw response: \(responseString)")
        
        // Find the end of headers by looking for the first occurrence of double newlines
        // Try different patterns in order of preference
        let separators = ["\r\n\r\n", "\n\r\n", "\r\n\n", "\n\n"]
        var headEndRange: Range<String.Index>?
        var usedSeparator: String?
        
        for separator in separators {
            if let range = responseString.range(of: separator) {
                headEndRange = range
                usedSeparator = separator
                break
            }
        }
        
        guard let range = headEndRange,
              let separator = usedSeparator else {
            Self.log.debug("Could not find header/body separator")
            return nil
        }
        
        let head = String(responseString[..<range.lowerBound])
        
        // Calculate body start position in bytes, not string characters
        let headerBytes = head.data(using: .utf8)?.count ?? 0
        let separatorBytes = separator.data(using: .utf8)?.count ?? 0
        let bodyStartIndex = headerBytes + separatorBytes
        
        let body = data.dropFirst(bodyStartIndex)
        
        Self.log.debug("Headers: \(head)")
        Self.log.debug("Separator used: \(separator.debugDescription)")
        Self.log.debug("Body start at byte: \(bodyStartIndex)")
        Self.log.debug("Body length: \(body.count) bytes")
        
        // Check if body starts with valid JSON
        if let bodyString = String(data: body, encoding: .utf8) {
            Self.log.debug("Body content: \(bodyString)")
        }

        // Determine line separator for parsing headers
        let lineSeparator: String
        if head.contains("\r\n") {
            lineSeparator = "\r\n"
        } else {
            lineSeparator = "\n"
        }
        
        let lines = head.split(separator: lineSeparator, omittingEmptySubsequences: false)
        
        guard let statusLine = lines.first,
              statusLine.hasPrefix("HTTP/"),
              let codeStr = statusLine.split(separator: " ").dropFirst().first,
              let code = Int(codeStr) else {
            Self.log.error("Could not parse status line: \(lines.first ?? "nil")")
            return nil
        }

        var headers: [String: String] = [:]
        
        for line in lines.dropFirst() {
            let lineStr = String(line)
            
            if let separator = lineStr.firstIndex(of: ":") {
                let key = lineStr[..<separator].trimmingCharacters(in: .whitespaces)
                let value = lineStr[lineStr.index(after: separator)...].trimmingCharacters(in: .whitespaces)
                headers[key] = value
            }
        }
        
        guard let response = HTTPURLResponse(url: url, statusCode: code, httpVersion: nil, headerFields: headers) else {
            Self.log.error("Could not create HTTPURLResponse")
            return nil
        }
        
        Self.log.info("Successfully parsed HTTP response - status: \(code), headers: \(headers.count)")
        return (response, Data(body))
    }

    private func withTimeout<T>(seconds: TimeInterval, _ op: @escaping () async throws -> T) async throws -> T {
        return try await withThrowingTaskGroup(of: T.self) { group in
            group.addTask { try await op() }
            group.addTask {
                try await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                throw NetworkHTTPError.timeout
            }
            
            defer { group.cancelAll() }
            
            for try await result in group {
                return result
            }
            
            throw NetworkHTTPError.timeout
        }
    }
}
