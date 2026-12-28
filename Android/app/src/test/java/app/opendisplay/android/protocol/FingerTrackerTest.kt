package app.opendisplay.android.protocol

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class FingerTrackerTest {
    private val tracker = FingerTracker()

    private fun f(id: Int, x: Double) = TouchFinger(id, x, 0.5)

    private fun update(vararg down: TouchFinger, pen: Boolean = false, offer: Int? = 1) =
        tracker.update(down.toList(), pen, offer)

    @Test
    fun aReusedPointerIdIsANewFinger() {
        assertEquals(listOf(f(1, 0.1)), update(f(0, 0.1)))
        assertEquals(listOf(f(1, 0.1), f(2, 0.8)), update(f(0, 0.1), f(1, 0.8)))
        assertEquals(listOf(f(2, 0.7)), update(f(1, 0.7)))
        assertEquals(listOf(f(3, 0.2), f(2, 0.7)), update(f(0, 0.2), f(1, 0.7)))
        assertEquals(emptyList<TouchFinger>(), update())
        assertNull("the last lift is sent once", update())
    }

    @Test
    fun aFingerThatDoesNotMoveIsNotSentAgain() {
        assertNotNull(update(f(0, 0.1)))
        assertNull(update(f(0, 0.1)))
    }

    @Test
    fun anOfferWaitsForTheNextGesture() {
        assertNull(update(f(0, 0.1), offer = null))
        assertNull(update(f(0, 0.2)))
        assertFalse(tracker.isNative)
        assertNull(update())
        assertFalse("the old code still gets the lift", tracker.isNative)
        assertNotNull(update(f(0, 0.1)))
        assertTrue(tracker.isNative)
    }

    @Test
    fun aGestureDoesNotOutliveItsOffer() {
        assertNotNull(update(f(0, 0.1)))
        assertEquals(emptyList<TouchFinger>(), update(f(0, 0.2), offer = null))
        assertTrue("the old code does not get the finger either", tracker.isNative)
        assertNull(update(f(0, 0.3), offer = 2))
        assertNull(update(offer = 2))
        assertEquals(1, update(f(0, 0.4), offer = 2)?.size)
    }

    @Test
    fun thePenLiftsRestingFingers() {
        assertNotNull(update(f(0, 0.1)))
        assertEquals(emptyList<TouchFinger>(), update(f(0, 0.1), pen = true))
        assertNull(update(f(0, 0.2)))
        assertEquals(listOf(f(2, 0.8)), update(f(0, 0.2), f(1, 0.8)))
    }

    @Test
    fun leavingTheForegroundLiftsAll() {
        assertFalse(tracker.liftAll())
        assertNotNull(update(f(0, 0.1)))
        assertTrue(tracker.liftAll())
        assertNull(update(f(0, 0.2)))
        assertFalse(tracker.liftAll())
    }

    @Test
    fun theMessageListsTheFingers() {
        val json = JSONObject(Messages.touches(listOf(f(7, 0.25)), cancelled = false, t = 5.0).toString())
        assertEquals("touches", json.getString("type"))
        val contact = json.getJSONArray("contacts").getJSONObject(0)
        assertEquals(7, contact.getInt("id"))
        assertEquals(0.25, contact.getDouble("x"), 0.0)
        assertEquals(0.5, contact.getDouble("y"), 0.0)
        assertEquals(5.0, json.getDouble("t"), 0.0)
        assertFalse(json.has("cancelled"))
        val lift = Messages.touches(emptyList(), cancelled = true, t = null)
        assertEquals(0, lift.getJSONArray("contacts").length())
        assertTrue(lift.getBoolean("cancelled"))
        assertFalse(lift.has("t"))
    }
}
