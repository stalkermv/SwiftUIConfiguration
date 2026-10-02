# Contributing to SwiftUIConfiguration

Hey! Thanks for checking this out! 👋

## Found a Bug? 🐛

Just [open an issue](https://github.com/stalkermv/SwiftUIConfiguration/issues/new) and tell me:
- What you expected to happen
- What actually happened
- How to reproduce it

That's it! No need for formal bug reports.

## Want to Contribute? 🚀

Awesome! Here's how:

1. **Fork and clone**
   ```bash
   git clone https://github.com/YOUR_USERNAME/SwiftUIConfiguration.git
   ```

2. **Make your changes**
   - Add features, fix bugs, improve docs - whatever!
   - Run `swift test` to make sure tests pass
   - Add tests if you're adding new features

3. **Send a PR**
   - Push to your fork
   - Open a pull request
   - I'll review it ASAP

That's all! No complicated process.

## Code Style

Just try to match the existing code style:
- Use Apple naming conventions
- Add doc comments (`///`) for public APIs
- Keep it clean and readable

If something's unclear, just ask in the PR!

## Running Builds and Tests

SwiftUIConfiguration requires Swift 6.2+ and enforces strict concurrency checking across all modules:

```bash
# 1. Resolve package dependencies
swift package resolve

# 2. Build the package
swift build

# 3. Build with strict concurrency checking
swift build -Xswiftc -strict-concurrency=complete

# 4. Run the test suite
swift test

# 5. Run tests with strict concurrency checking
swift test -Xswiftc -strict-concurrency=complete
```

Ensure all tests pass and compile cleanly without concurrency warnings before opening a pull request.

## Questions?

- Open an issue
- Ping me on GitHub: [@stalkermv](https://github.com/stalkermv)
- Or just ask in your PR

## License

By contributing, you agree your code will be under the MIT license (same as the project).

---

That's it! Keep it simple. Looking forward to your contributions! 🎉

