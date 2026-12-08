// AN-03: the notification extension. A message push becomes a communication notification: the sender's
// face (GET /avatar.png) and name on the notification, like a messaging app, grouped per chat. Other
// pushes pass through unchanged. If anything fails or time runs out, the push shows as it came.
// AN-05: a push with a photo (data.image: a post's photo on a like or comment) shows it.
import Intents
import UIKit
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
    if let image = info["image"] as? String {
      return loadImage(image, maxBytes: 4 * 1024 * 1024) { [weak self] data in
        guard let self else { return }
        self.finish(self.withPhoto(request.content, data: data))
      }
    }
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

  /// The photo as a JPEG attachment (posts are WebP, which attachments do not take).
  private func withPhoto(_ content: UNNotificationContent, data: Data?) -> UNNotificationContent {
    guard let data, let image = UIImage(data: data), let jpeg = image.jpegData(compressionQuality: 0.85)
    else { return content }
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).jpg")
    guard (try? jpeg.write(to: file)) != nil,
      let attachment = try? UNNotificationAttachment(identifier: "photo", url: file, options: nil),
      let copy = content.mutableCopy() as? UNMutableNotificationContent
    else { return content }
    copy.attachments = [attachment]
    return copy
  }

  /// An image (the avatar PNG, a post photo); nil (and the push shows without it) when it cannot be had
  /// in 5 seconds.
  private func loadImage(_ link: String?, maxBytes: Int = 512 * 1024, done: @escaping (Data?) -> Void) {
    guard let link, link.hasPrefix("https://"), let url = URL(string: link) else { return done(nil) }
    var request = URLRequest(url: url)
    request.timeoutInterval = 5
    URLSession.shared.dataTask(with: request) { data, response, _ in
      let ok = (response as? HTTPURLResponse)?.statusCode == 200 && (data?.count ?? 0) < maxBytes
      done(ok ? data : nil)
    }.resume()
  }
}
