fun provideFoo(
    api: Api,
): FooRepository = FooRepositoryImpl(api)

fun makeShape(
    s: Int,
): Shape = Sq(s)
