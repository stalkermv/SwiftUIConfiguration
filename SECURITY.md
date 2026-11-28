# Security Policy

## Reporting Security Issues

Found a security issue? Please let me know!

**Don't post it publicly** - instead:
- Email me or use [GitHub Security Advisories](https://github.com/stalkermv/SwiftUIConfiguration/security/advisories/new)
- I'll respond as soon as I can (usually within a few days)

## Security Tips

### Handling Secrets

Mark sensitive values as secrets:

```swift
import SwiftUIConfiguration

extension ConfigurationValues {
    @ConfigurationEntry
    public var apiKey: ConfigurationKey<String> =
        .init("API_KEY", default: "", isSecret: true)
}
```

### Best Practices
- Don't commit secrets to git
- Use environment variables or secure stores for production
- Mark sensitive config with `isSecret: true`

## Dependencies

This library depends on [swift-configuration](https://github.com/apple/swift-configuration). Check their [security policy](https://github.com/apple/swift-configuration/security/policy) too.

