//
//  ConfigurationValueBinding+BytesAndArrays.swift
//  SwiftUIConfiguration
//

import Configuration
import Foundation

// The built-in byte-valued and array-valued bindings.

extension ConfigurationValueBinding where Value == [UInt8] {
    static var bytes: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [[UInt8]] {
    static var byteChunkArray: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [String] {
    static var stringArray: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Int] {
    static var intArray: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Double] {
    static var doubleArray: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Bool] {
    static var boolArray: Self {
        Self { reader, key, isSecret, fallback, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret, default: fallback) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [UInt8]? {
    static var optionalBytes: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBytes(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [[UInt8]]? {
    static var optionalByteChunkArray: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchByteChunkArray(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [String]? {
    static var optionalStringArray: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchStringArray(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Int]? {
    static var optionalIntArray: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchIntArray(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Double]? {
    static var optionalDoubleArray: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchDoubleArray(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}

extension ConfigurationValueBinding where Value == [Bool]? {
    static var optionalBoolArray: Self {
        Self { reader, key, isSecret, _, yield in
            try await reader.watchBoolArray(forKey: key, isSecret: isSecret) {
                await forward($0, to: yield)
            }
        }
    }
}
