//
//  FrozenPropertyListLookup.swift
//  PropertyListConfiguration
//

import Configuration

/// Why a frozen value could not be read.
///
/// The public providers each translate this into their own public error, so the shared type does
/// not decide what a provider's error surface looks like.
package enum FrozenLookupError: Error, Sendable {
    /// The stored value exists but cannot be read as the requested type.
    ///
    /// `sourceType` is the metatype of the stored value, carried across from the freeze. It is
    /// never a reconstructed name, so an arbitrary custom source type survives to the public
    /// error without any instance of it being retained.
    case typeMismatch(sourceType: Any.Type)
    /// The key's path leads into a malformed or cyclic part of the frozen graph.
    ///
    /// Distinct from an absent key on purpose: a broken graph must not look like a missing
    /// value, or a misconfigured bundle would read as healthy and silently return defaults.
    ///
    /// `sourceType` is likewise the stored value's metatype.
    case malformedBranch(sourceType: Any.Type)
}

/// Resolves a configuration key against a frozen property-list graph.
///
/// Both public providers share this type, so the *same* operation answers every one of the five
/// provider/snapshot paths (`value`, `fetchValue`, `watchValue`, `snapshot().value`,
/// `watchSnapshot`). Secrecy and decoding therefore cannot drift between them: there is one
/// implementation, not one per provider.
package struct FrozenPropertyListLookup: Sendable {
    /// The frozen graph. Value semantics, so a provider and a snapshot built from it hold equal
    /// data without either retaining the source.
    private let list: FrozenPropertyList

    /// Whether `key.components` is one literal key or a path to walk.
    ///
    /// The two public providers genuinely disagree here, and collapsing them would be a
    /// behaviour change rather than a simplification: `XcodeConfigProvider` reads
    /// `["api", "timeout"]` as the literal key `"api.timeout"`, while `InfoPlistProvider` walks
    /// `api` → `timeout`. So the lookup is told which mode its provider uses.
    private let resolvesFlatKeys: Bool

    /// Decides which keys are secret, receiving the *decoded* content so a dynamic specifier
    /// never sees an `Any` from the original plist graph.
    private let secretsSpecifier: SecretsSpecifier<String, ConfigContent>

    /// Creates a lookup over `list`.
    package init(
        _ list: FrozenPropertyList,
        secretsSpecifier: SecretsSpecifier<String, ConfigContent>,
        resolvesFlatKeys: Bool = false
    ) {
        self.list = list
        self.secretsSpecifier = secretsSpecifier
        self.resolvesFlatKeys = resolvesFlatKeys
    }

    /// Resolves `key` as `type`.
    ///
    /// - Parameter key: The provider's view of the key. Its components select the value, and
    ///   its dot-joined form is what the secrets specifier sees, so a reader prefix is included
    ///   and context is not.
    /// - Returns: A lookup result whose value is `nil` when the key is genuinely absent.
    /// - Throws: ``FrozenLookupError`` when a present value cannot be read as `type`, or when
    ///   the path enters a malformed part of the graph.
    package func value(forKey key: AbsoluteConfigKey, type: ConfigType) throws -> LookupResult {
        let encodedKey = Self.encode(key)
        let value = try resolve(key.components)
        guard let value else {
            return LookupResult(encodedKey: encodedKey, value: nil)
        }
        // Decode first, then classify: a dynamic specifier receives the typed content, never
        // the raw plist object, so it cannot observe or re-expose an unsupported payload.
        //
        // A decode failure is reported as a type mismatch rather than escaping as the value's
        // own error: the shared error carries no key or requested type, and a caller should
        // never have to know that this layer exists.
        let content: ConfigContent
        do {
            content = try value.decoded(as: type)
        } catch {
            throw FrozenLookupError.typeMismatch(sourceType: value.sourceType)
        }
        let isSecret = secretsSpecifier.isSecret(key: encodedKey, value: content)
        return LookupResult(encodedKey: encodedKey, value: ConfigValue(content, isSecret: isSecret))
    }

    /// The provider's key spelling: components joined by a dot.
    package static func encode(_ key: AbsoluteConfigKey) -> String {
        key.components.joined(separator: ".")
    }

    /// Walks `components` through the frozen tree.
    ///
    /// The walk is over frozen Swift values, so it cannot recurse without bound and cannot trap
    /// on a mutable Foundation subclass.
    private func resolve(_ components: [String]) throws -> PropertyListValue? {
        if resolvesFlatKeys {
            let flat = list.root[components.joined(separator: ".")]
            guard let flat, !flat.isUnreadable else {
                if let flat, flat.isUnreadable {
                    throw FrozenLookupError.malformedBranch(sourceType: flat.sourceType)
                }
                return nil
            }
            return flat
        }

        var current: PropertyListValue = .dictionary(list.root)
        for (index, component) in components.enumerated() {
            // Every node *entered* must be readable, not just the final one. A cyclic or
            // otherwise malformed container part-way along the path makes the whole path
            // unreadable; checking only the leaf would let a sibling under the same broken
            // container resolve as if the graph were sound.
            if current.isUnreadable {
                throw FrozenLookupError.malformedBranch(sourceType: current.sourceType)
            }
            guard case .dictionary(let dictionary) = current else {
                // Walking into a non-dictionary is a malformed path, not an absent key.
                throw FrozenLookupError.malformedBranch(sourceType: current.sourceType)
            }
            guard let next = dictionary[component] else {
                _ = index
                return nil
            }
            current = next
        }
        if current.isUnreadable {
            throw FrozenLookupError.malformedBranch(sourceType: current.sourceType)
        }
        return current
    }
}