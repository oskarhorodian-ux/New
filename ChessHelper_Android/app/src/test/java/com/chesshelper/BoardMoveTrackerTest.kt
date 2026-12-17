package com.chesshelper

import org.junit.Assert.assertEquals
import org.junit.Test

class BoardMoveTrackerTest {
    @Test fun recognizesKingSideCastling() {
        val tracker = BoardMoveTracker()
        tracker.reset("r3k2r/8/8/8/8/8/8/R3K2R w KQkq - 0 1")
        val result = tracker.update("r3k2r/8/8/8/8/8/8/R4RK1")
        assertEquals("e1g1", result.move)
        assertEquals("kq", result.fen.split(" ")[2])
        assertEquals("b", result.fen.split(" ")[1])
    }

    @Test fun recognizesPromotion() {
        val tracker = BoardMoveTracker()
        tracker.reset("4k3/P7/8/8/8/8/8/4K3 w - - 0 1")
        val result = tracker.update("Q3k3/8/8/8/8/8/8/4K3")
        assertEquals("a7a8q", result.move)
        assertEquals("b", result.fen.split(" ")[1])
    }

    @Test fun recognizesEnPassant() {
        val tracker = BoardMoveTracker()
        tracker.reset("4k3/8/8/3pP3/8/8/8/4K3 w - d6 0 1")
        val result = tracker.update("4k3/8/3P4/8/8/8/8/4K3")
        assertEquals("e5d6", result.move)
        assertEquals(0, result.fen.split(" ")[4].toInt())
    }

    @Test fun rejectsAmbiguousMultiPieceChange() {
        val tracker = BoardMoveTracker()
        tracker.reset("rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1")
        val result = tracker.update("rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR")
        // A single e-pawn move is unambiguous and should be accepted.
        assertEquals(true, result.accepted)
        val ambiguous = tracker.update("rnbqkbnr/pppp1ppp/8/4p3/4P1P1/8/PPPP1P1P/RNBQKBNR")
        assertEquals(false, ambiguous.accepted)
    }
    @Test fun infersMoverOnlyWhenUniqueOnReconnect() {
        val tracker = BoardMoveTracker()
        val start = "rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR"
        val afterBlack = "rnbqkbnr/pppp1ppp/8/4p3/8/8/PPPPPPPP/RNBQKBNR"
        val result = tracker.bootstrapFromTransition(start, afterBlack)
        assertEquals(true, result.accepted)
        assertEquals("e7e5", result.move)
        assertEquals("w", result.fen.split(" ")[1])
    }

    @Test fun rejectsRookMoveThroughBlockingKing() {
        val tracker = BoardMoveTracker()
        tracker.reset("4k3/8/8/8/8/8/8/R3K3 w - - 0 1")
        val result = tracker.update("4k3/8/8/8/8/8/8/4K2R")
        assertEquals(false, result.accepted)
        assertEquals("w", result.fen.split(" ")[1])
    }

    @Test fun rejectsEnPassantWithoutFenTargetSquare() {
        val tracker = BoardMoveTracker()
        tracker.reset("4k3/8/8/3pP3/8/8/8/4K3 w - - 0 1")
        val result = tracker.update("4k3/8/3P4/8/8/8/8/4K3")
        assertEquals(false, result.accepted)
    }

}
