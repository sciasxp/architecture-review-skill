interface BarRepository { fun x(): Int }
class BarRepositoryImpl @Inject constructor(
    private val api: Api,
) : BarRepository { override fun x() = 1 }
