import Shop

// price as a String: the only form a patch has for it is a replacement of the property.
extension Cart {
    @_dynamicReplacement(for: price)
    public var priceAsString: String {
        "five"
    }
}
