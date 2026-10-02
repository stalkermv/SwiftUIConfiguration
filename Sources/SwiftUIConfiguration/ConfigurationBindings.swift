//
//  ConfigurationBindings.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

/// Built-in typed reader witnesses for watching configuration values.
public enum ConfigurationBindings {
    // MARK: - Scalar Bindings

    public static var string: ConfigurationValueBinding<String> {
        ConfigurationValueBinding(
            identity: "string",
            type: .string,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalString: ConfigurationValueBinding<String?> {
        ConfigurationValueBinding(
            identity: "optionalString",
            type: .string,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchString(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var int: ConfigurationValueBinding<Int> {
        ConfigurationValueBinding(
            identity: "int",
            type: .int,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalInt: ConfigurationValueBinding<Int?> {
        ConfigurationValueBinding(
            identity: "optionalInt",
            type: .int,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchInt(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var double: ConfigurationValueBinding<Double> {
        ConfigurationValueBinding(
            identity: "double",
            type: .double,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalDouble: ConfigurationValueBinding<Double?> {
        ConfigurationValueBinding(
            identity: "optionalDouble",
            type: .double,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchDouble(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var bool: ConfigurationValueBinding<Bool> {
        ConfigurationValueBinding(
            identity: "bool",
            type: .bool,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalBool: ConfigurationValueBinding<Bool?> {
        ConfigurationValueBinding(
            identity: "optionalBool",
            type: .bool,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchBool(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - Byte Bindings

    public static var bytes: ConfigurationValueBinding<[UInt8]> {
        ConfigurationValueBinding(
            identity: "bytes",
            type: .bytes,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalBytes: ConfigurationValueBinding<[UInt8]?> {
        ConfigurationValueBinding(
            identity: "optionalBytes",
            type: .bytes,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var byteChunkArray: ConfigurationValueBinding<[[UInt8]]> {
        ConfigurationValueBinding(
            identity: "byteChunkArray",
            type: .byteChunkArray,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalByteChunkArray: ConfigurationValueBinding<[[UInt8]]?> {
        ConfigurationValueBinding(
            identity: "optionalByteChunkArray",
            type: .byteChunkArray,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - Array Bindings

    public static var stringArray: ConfigurationValueBinding<[String]> {
        ConfigurationValueBinding(
            identity: "stringArray",
            type: .stringArray,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalStringArray: ConfigurationValueBinding<[String]?> {
        ConfigurationValueBinding(
            identity: "optionalStringArray",
            type: .stringArray,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var intArray: ConfigurationValueBinding<[Int]> {
        ConfigurationValueBinding(
            identity: "intArray",
            type: .intArray,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalIntArray: ConfigurationValueBinding<[Int]?> {
        ConfigurationValueBinding(
            identity: "optionalIntArray",
            type: .intArray,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var doubleArray: ConfigurationValueBinding<[Double]> {
        ConfigurationValueBinding(
            identity: "doubleArray",
            type: .doubleArray,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalDoubleArray: ConfigurationValueBinding<[Double]?> {
        ConfigurationValueBinding(
            identity: "optionalDoubleArray",
            type: .doubleArray,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var boolArray: ConfigurationValueBinding<[Bool]> {
        ConfigurationValueBinding(
            identity: "boolArray",
            type: .boolArray,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static var optionalBoolArray: ConfigurationValueBinding<[Bool]?> {
        ConfigurationValueBinding(
            identity: "optionalBoolArray",
            type: .boolArray,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - ExpressibleByConfigString Conversion Bindings

    public static func string<Value: ExpressibleByConfigString & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding(
            identity: "string(as:\(Value.self))",
            type: .string,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(forKey: key, as: type, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static func optionalString<Value: ExpressibleByConfigString & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value?> {
        ConfigurationValueBinding(
            identity: "optionalString(as:\(Value.self))",
            type: .string,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchString(forKey: key, as: type, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - ExpressibleByConfigInt Conversion Bindings

    public static func int<Value: ExpressibleByConfigInt & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding(
            identity: "int(as:\(Value.self))",
            type: .int,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(forKey: key, as: type, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static func optionalInt<Value: ExpressibleByConfigInt & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value?> {
        ConfigurationValueBinding(
            identity: "optionalInt(as:\(Value.self))",
            type: .int,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchInt(forKey: key, as: type, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - RawRepresentable<String> Conversion Bindings

    public static func string<Value: RawRepresentable<String> & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding(
            identity: "string(as:\(Value.self))",
            type: .string,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchString(forKey: key, as: type, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static func optionalString<Value: RawRepresentable<String> & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value?> {
        ConfigurationValueBinding(
            identity: "optionalString(as:\(Value.self))",
            type: .string,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchString(forKey: key, as: type, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    // MARK: - RawRepresentable<Int> Conversion Bindings

    public static func int<Value: RawRepresentable<Int> & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value> {
        ConfigurationValueBinding(
            identity: "int(as:\(Value.self))",
            type: .int,
            policy: .defaultValue
        ) { reader, key, isSecret, defaultValue, yield in
            try await reader.watchInt(forKey: key, as: type, isSecret: isSecret, default: defaultValue) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }

    public static func optionalInt<Value: RawRepresentable<Int> & Sendable>(
        as type: Value.Type = Value.self
    ) -> ConfigurationValueBinding<Value?> {
        ConfigurationValueBinding(
            identity: "optionalInt(as:\(Value.self))",
            type: .int,
            policy: .optional
        ) { reader, key, isSecret, _, yield in
            try await reader.watchInt(forKey: key, as: type, isSecret: isSecret) { updates in
                for await value in updates {
                    await yield(.success(value))
                }
            }
        }
    }
}
