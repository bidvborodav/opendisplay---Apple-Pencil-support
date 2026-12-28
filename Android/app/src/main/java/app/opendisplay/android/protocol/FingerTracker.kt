package app.opendisplay.android.protocol

/** One finger on the glass (PROTOCOL.md 6.9): normalized video coordinates. */
data class TouchFinger(val id: Int, val x: Double, val y: Double)

/**
 * Decides for each gesture whether its fingers go out as `touches` or the old
 * way, and names them, matching iOS/FingerTracker.swift. A gesture lasts from
 * the first finger that lands until the last one lifts, and never mixes both.
 */
class FingerTracker {
    /** The sender's offer that this gesture started under. */
    private var offer: Int? = null
    private var onGlass = emptySet<Int>()
    /** Lifted for the sender while still on the glass. They do nothing until they really lift. */
    private var ignored = emptySet<Int>()
    /** Android reuses its pointer ids, the wire must not. */
    private val ids = mutableMapOf<Int, Int>()
    private var nextId = 1
    private var sent = emptyList<TouchFinger>()

    /** This gesture goes out as `touches`, so the old gesture code must not see it. */
    val isNative: Boolean get() = offer != null

    /**
     * [down]: every finger on the glass now, by Android's pointer id. [now]: a
     * number that is new each time the sender turns real touch on, null while
     * it is off. Returns the fingers to send, or null when there is nothing to send.
     */
    fun update(down: List<TouchFinger>, penDown: Boolean, now: Int?): List<TouchFinger>? {
        val keys = down.map { it.id }.toSet()
        if (onGlass.isEmpty() && keys.isNotEmpty()) offer = now
        onGlass = keys
        if (!isNative) return null
        ignored = if (penDown || offer != now) keys else ignored intersect keys
        ids.keys.retainAll(keys)
        val fingers = down.filter { it.id !in ignored }.map { it.copy(id = ids.getOrPut(it.id) { nextId++ }) }
        if (fingers == sent) return null
        sent = fingers
        return fingers
    }

    /** The app leaves the foreground. True when the sender has to be told. */
    fun liftAll(): Boolean {
        ignored = onGlass
        return sent.isNotEmpty().also { sent = emptyList() }
    }
}
