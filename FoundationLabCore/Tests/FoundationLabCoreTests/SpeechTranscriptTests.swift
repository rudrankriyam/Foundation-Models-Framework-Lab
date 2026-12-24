import Testing

struct SpeechTranscriptTests {
    @Test func failureKeepsTextOfAnEarlierRequest() {
        var transcript = SpeechTranscript()
        transcript.beginRequest()
        #expect(transcript.receiveResult("Hello", isFinal: true, endsUtterance: true) == .restartRequest)

        transcript.beginRequest()
        #expect(transcript.receiveError(isNoSpeech: false) == .finish)
        #expect(transcript.text == "Hello")
    }

    @Test func failureWithoutTextFails() {
        var transcript = SpeechTranscript()
        transcript.beginRequest()
        #expect(transcript.receiveError(isNoSpeech: false) == .fail)
    }
}
