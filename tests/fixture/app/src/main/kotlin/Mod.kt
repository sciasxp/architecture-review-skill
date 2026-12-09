abstract class Mod { @Binds abstract fun bind(impl: BarRepositoryImpl): BarRepository }
class UsesBar(private val bar: BarRepository)
