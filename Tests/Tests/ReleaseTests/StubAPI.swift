import Foundation

/// Fake AffiliationOS API: the tests never reach the real one.
/// Each instance has its own host, so tests can run in parallel.
final class StubAPI: Sendable {
	enum Reply {
		case response(status: Int, body: String)
		case offline

		static func attributed(_ isAttributed: Bool) -> Reply {
			return .response(status: 200, body: #"{"attributed":\#(isAttributed)}"#)
		}
	}

	struct Request {
		let method: String?
		let path: String?
		let body: Data
	}

	let baseURL: URL
	private let host: String

	/// - Parameter replies: Replies sent in order. The last one is repeated.
	init(_ replies: Reply...) {
		host = "\(UUID().uuidString.lowercased()).test"
		baseURL = URL(string: "https://\(host)")!
		StubRegistry.register(host: host, replies: replies)
	}

	var requests: [Request] {
		return StubRegistry.requests(host: host)
	}
}

/// `URLSession` creates the `URLProtocol` instances itself: they find their stub through the request host.
private enum StubRegistry {
	private static let lock = NSLock()
	nonisolated(unsafe) private static var replies: [String: [StubAPI.Reply]] = [:]
	nonisolated(unsafe) private static var requests: [String: [StubAPI.Request]] = [:]
	private static let isInstalled = URLProtocol.registerClass(StubURLProtocol.self)

	static func register(host: String, replies newReplies: [StubAPI.Reply]) {
		precondition(isInstalled)
		lock.withLock { replies[host] = newReplies }
	}

	static func isStubbed(host: String?) -> Bool {
		return lock.withLock { host.map { replies[$0] != nil } ?? false }
	}

	static func requests(host: String) -> [StubAPI.Request] {
		return lock.withLock { requests[host] ?? [] }
	}

	static func receive(_ request: StubAPI.Request, host: String) -> StubAPI.Reply {
		return lock.withLock {
			requests[host, default: []].append(request)

			guard let next = replies[host]?.first else {
				return .offline
			}

			if let count = replies[host]?.count, count > 1 {
				replies[host]?.removeFirst()
			}

			return next
		}
	}
}

private final class StubURLProtocol: URLProtocol, @unchecked Sendable {
	override class func canInit(with request: URLRequest) -> Bool {
		return StubRegistry.isStubbed(host: request.url?.host)
	}

	override class func canonicalRequest(for request: URLRequest) -> URLRequest {
		return request
	}

	override func startLoading() {
		guard let url = request.url, let host = url.host else {
			client?.urlProtocol(self, didFailWithError: URLError(.badURL))
			return
		}

		let received = StubAPI.Request(method: request.httpMethod, path: url.path, body: readBody())

		switch StubRegistry.receive(received, host: host) {
		case .offline:
			client?.urlProtocol(self, didFailWithError: URLError(.notConnectedToInternet))
		case let .response(status, body):
			let response = HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil)!
			client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
			client?.urlProtocol(self, didLoad: Data(body.utf8))
			client?.urlProtocolDidFinishLoading(self)
		}
	}

	override func stopLoading() {}

	/// `URLSession` turns `httpBody` into a stream before it reaches a `URLProtocol`.
	private func readBody() -> Data {
		guard let stream = request.httpBodyStream else {
			return request.httpBody ?? Data()
		}

		stream.open()
		defer { stream.close() }

		var body = Data()
		var buffer = [UInt8](repeating: 0, count: 4096)

		while true {
			let count = stream.read(&buffer, maxLength: buffer.count)

			guard count > 0 else {
				return body
			}

			body.append(contentsOf: buffer[..<count])
		}
	}
}
