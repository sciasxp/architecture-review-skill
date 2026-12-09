struct FakeClock {}
extension FakeClock: Clock {}
func f<T: Clock>(_ t: T) {}
class Box<T: FooService> {}
