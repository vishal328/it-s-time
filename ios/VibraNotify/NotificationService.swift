// AN-03: the notification extension. A message push becomes a communication notification: the sender's
// face (GET /avatar.png) and name on the notification, like a messaging app, grouped per chat. Other
// pushes pass through unchanged. If anything fails or time runs out, the push shows as it came.
import Intents
import UserNotifications

final class NotificationService: UNNotificationServiceExtension {
  private var deliver: ((UNNotificationContent) -> Void)?
  private var original: UNNotificationContent?

  override func didReceive(
    _ request: UNNotificationRequest, withContentHandler contentHandler: @escaping (UNNotificationContent) -> Void
  ) {
    deliver = contentHandler
    original = request.content
    let info = request.content.userInfo
    guard let type = info["type"] as? String, type == "chat.message" || type == "chat.request",
      let chatId = info["chatId"] as? String, let name = info["senderName"] as? String
    else { return contentHandler(request.content) }

    loadImage(info["senderAvatar"] as? String) { [weak self] data in
      guard let self else { return }
      self.finish(self.communication(request.content, chatId: chatId, name: name, senderId: info["senderId"] as? String, avatar: data))
    }
  }

  override func serviceExtensionTimeWillExpire() {
    if let original { finish(original) }
  }

  private func finish(_ content: UNNotificationContent) {
    deliver?(content)
    deliver = nil
  }

  private func communication(
    _ content: UNNotificationContent, chatId: String, name: String, senderId: String?, avatar: Data?
  ) -> UNNotificationContent {
    let sender = INPerson(
      personHandle: INPersonHandle(value: senderId ?? name, type: .unknown),
      nameComponents: nil,
      displayName: name,
      image: avatar.map { INImage(imageData: $0) },
      contactIdentifier: nil,
      customIdentifier: senderId)
    let intent = INSendMessageIntent(
      recipients: nil,
      outgoingMessageType: .outgoingMessageText,
      content: content.body,
      speakableGroupName: nil,
      conversationIdentifier: "chat-\(chatId)",
      serviceName: nil,
      sender: sender,
      attachments: nil)
    if let image = sender.image { intent.setImage(image, forParameterNamed: \.sender) }
    let interaction = INInteraction(intent: intent, response: nil)
    interaction.direction = .incoming
    interaction.donate(completion: nil)
    return (try? content.updating(from: intent)) ?? content
  }

  /// The avatar PNG; nil (and the push shows without a face) when it cannot be had in 5 seconds.
  private func loadImage(_ link: String?, done: @escaping (Data?) -> Void) {
    guard let link, link.hasPrefix("https://"), let url = URL(string: link) else { return done(nil) }
    var request = URLRequest(url: url)
    request.timeoutInterval = 5
    URLSession.shared.dataTask(with: request) { data, response, _ in
      let ok = (response as? HTTPURLResponse)?.statusCode == 200 && (data?.count ?? 0) < 512 * 1024
      done(ok ? data : nil)
    }.resume()
  }
}
