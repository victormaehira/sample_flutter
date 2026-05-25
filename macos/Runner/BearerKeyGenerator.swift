import Foundation
import Security

enum BearerKeyGenerator {
    static let defaultApplicationTag = "br.com.certisign.signtoken.bearerKey"

    enum GeneratorError: LocalizedError {
        case keyAlreadyExists(applicationTag: String, scope: String)
        case keychainQueryFailed(OSStatus, String)
        case keyGenerationFailed(String)
        case publicKeyExportFailed(String)

        var errorDescription: String? {
            switch self {
            case .keyAlreadyExists(let applicationTag, let scope):
                return "já existe uma chave com tag '\(applicationTag)' neste \(scope); abortando"
            case .keychainQueryFailed(let status, let detail):
                return "consulta ao keychain falhou (OSStatus \(status): \(detail))"
            case .keyGenerationFailed(let detail):
                return "SecKeyCreateRandomKey falhou: \(detail)"
            case .publicKeyExportFailed(let detail):
                return "SecKeyCopyExternalRepresentation falhou: \(detail)"
            }
        }
    }

    /// Gera um par RSA 2048 no keychain e devolve a chave pública em PEM.
    static func generate(
        keyLabel: String,
        applicationTag: String = defaultApplicationTag
    ) throws -> String {
        guard !keyLabel.isEmpty else {
            throw GeneratorError.keyGenerationFailed("keyLabel não pode ser vazio")
        }
        guard !applicationTag.isEmpty else {
            throw GeneratorError.keyGenerationFailed("applicationTag não pode ser vazio")
        }

        let accessGroup = resolveAccessGroup()

        switch try keyLookupStatus(applicationTag: applicationTag, accessGroup: accessGroup) {
        case .found:
            let scope = accessGroup.map { "access group '\($0)'" } ?? "keychain local"
            throw GeneratorError.keyAlreadyExists(applicationTag: applicationTag, scope: scope)
        case .notFound:
            break
        }

        let tag = Data(applicationTag.utf8)
        var privateKeyAttrs: [CFString: Any] = [
            kSecAttrIsPermanent: true,
            kSecAttrApplicationTag: tag,
            kSecAttrLabel: keyLabel,
        ]
        if let accessGroup {
            privateKeyAttrs[kSecAttrAccessGroup] = accessGroup
        }

        var attributes: [CFString: Any] = [
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeySizeInBits: 2048,
            kSecPrivateKeyAttrs: privateKeyAttrs,
        ]
        if accessGroup != nil {
            attributes[kSecUseDataProtectionKeychain] = true
        }

        var keyError: Unmanaged<CFError>?
        guard let privateKey = SecKeyCreateRandomKey(attributes as CFDictionary, &keyError) else {
            let desc = keyError?.takeRetainedValue().localizedDescription ?? "erro desconhecido"
            throw GeneratorError.keyGenerationFailed(desc)
        }

        guard let publicKey = SecKeyCopyPublicKey(privateKey) else {
            throw GeneratorError.publicKeyExportFailed("SecKeyCopyPublicKey falhou")
        }

        var exportError: Unmanaged<CFError>?
        guard let publicKeyDER = SecKeyCopyExternalRepresentation(publicKey, &exportError) else {
            let desc = exportError?.takeRetainedValue().localizedDescription ?? "erro desconhecido"
            throw GeneratorError.publicKeyExportFailed(desc)
        }

        return pemEncodePublicKey(publicKeyDER as Data)
    }

    private static func resolveAccessGroup() -> String? {
        guard let task = SecTaskCreateFromSelf(nil) else {
            return nil
        }

        guard let groups = SecTaskCopyValueForEntitlement(
            task,
            "keychain-access-groups" as CFString,
            nil
        ) as? [String], let group = groups.first else {
            return nil
        }

        return group
    }

    private enum KeyLookupStatus {
        case found
        case notFound
    }

    private static func keyLookupStatus(
        applicationTag: String,
        accessGroup: String?
    ) throws -> KeyLookupStatus {
        let tag = Data(applicationTag.utf8)
        var query: [CFString: Any] = [
            kSecClass: kSecClassKey,
            kSecAttrKeyType: kSecAttrKeyTypeRSA,
            kSecAttrKeyClass: kSecAttrKeyClassPrivate,
            kSecAttrApplicationTag: tag,
            kSecReturnRef: false,
            kSecMatchLimit: kSecMatchLimitOne,
        ]
        if let accessGroup {
            query[kSecAttrAccessGroup] = accessGroup
            query[kSecUseDataProtectionKeychain] = true
        }

        let status = SecItemCopyMatching(query as CFDictionary, nil)
        if status == errSecSuccess { return .found }
        if status == errSecItemNotFound { return .notFound }

        let detail = SecCopyErrorMessageString(status, nil) as String? ?? "sem descrição"
        throw GeneratorError.keychainQueryFailed(status, detail)
    }

    private static func pemEncodePublicKey(_ der: Data) -> String {
        let base64 = der.base64EncodedString(options: [.lineLength64Characters, .endLineWithLineFeed])
        return "-----BEGIN PUBLIC KEY-----\n\(base64)\n-----END PUBLIC KEY-----\n"
    }
}
