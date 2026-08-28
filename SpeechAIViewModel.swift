import Foundation
import SwiftUI
import AVFoundation
import Combine

final class SpeechAIViewModel: NSObject, ObservableObject {

    // =====================================================
    // SERVER
    // =====================================================

    private let serverURL = "http://10.0.0.8:8000"


    // =====================================================
    // UI STATE
    // =====================================================

    @Published var transcript: String = ""
    @Published var question: String = ""
    @Published var answer: String = ""

    @Published var isRecording: Bool = false
    @Published var isTranscribing: Bool = false
    @Published var isAsking: Bool = false

    @Published var errorMessage: String?


    // =====================================================
    // AUDIO RECORDER
    // =====================================================

    private var audioRecorder: AVAudioRecorder?
    private var audioFileURL: URL?


    // =====================================================
    // START RECORDING
    // =====================================================

    func startRecording() {

        errorMessage = nil

        let audioSession = AVAudioSession.sharedInstance()

        do {

            try audioSession.setCategory(
                .record,
                mode: .measurement,
                options: []
            )

            try audioSession.setActive(
                true,
                options: .notifyOthersOnDeactivation
            )

            let documentsDirectory =
                FileManager.default.urls(
                    for: .documentDirectory,
                    in: .userDomainMask
                )[0]

            let fileURL =
                documentsDirectory.appendingPathComponent(
                    "recording.wav"
                )

            audioFileURL = fileURL


            let settings: [String: Any] = [

                AVFormatIDKey:
                    Int(kAudioFormatLinearPCM),

                AVSampleRateKey:
                    16000,

                AVNumberOfChannelsKey:
                    1,

                AVLinearPCMBitDepthKey:
                    16,

                AVLinearPCMIsFloatKey:
                    false,

                AVLinearPCMIsBigEndianKey:
                    false
            ]


            audioRecorder =
                try AVAudioRecorder(
                    url: fileURL,
                    settings: settings
                )

            audioRecorder?.prepareToRecord()

            audioRecorder?.record()

            isRecording = true

        } catch {

            errorMessage =
                "Could not start recording: \(error.localizedDescription)"
        }
    }


    // =====================================================
    // STOP RECORDING
    // =====================================================

    func stopRecording() {

        audioRecorder?.stop()

        isRecording = false

        audioRecorder = nil

        guard let fileURL = audioFileURL else {
            errorMessage = "Recording file was not created."
            return
        }

        uploadAudio(fileURL: fileURL)
    }


    // =====================================================
    // UPLOAD AUDIO TO WHISPER
    // =====================================================

    private func uploadAudio(fileURL: URL) {

        errorMessage = nil
        isTranscribing = true

        guard let url =
                URL(
                    string:
                        "\(serverURL)/transcribe"
                ) else {

            isTranscribing = false
            errorMessage = "Invalid server URL."

            return
        }


        var request = URLRequest(url: url)

        request.httpMethod = "POST"

        let boundary =
            "Boundary-\(UUID().uuidString)"

        request.setValue(
            "multipart/form-data; boundary=\(boundary)",
            forHTTPHeaderField: "Content-Type"
        )


        do {

            let audioData =
                try Data(contentsOf: fileURL)

            var body = Data()

            body.append(
                "--\(boundary)\r\n"
                    .data(using: .utf8)!
            )

            body.append(
                "Content-Disposition: form-data; name=\"file\"; filename=\"recording.wav\"\r\n"
                    .data(using: .utf8)!
            )

            body.append(
                "Content-Type: audio/wav\r\n\r\n"
                    .data(using: .utf8)!
            )

            body.append(audioData)

            body.append(
                "\r\n--\(boundary)--\r\n"
                    .data(using: .utf8)!
            )


            URLSession.shared.upload(
                for: request,
                from: body
            ) { [weak self] data, response, error in

                DispatchQueue.main.async {

                    self?.isTranscribing = false


                    if let error = error {

                        self?.errorMessage =
                            "Upload failed: \(error.localizedDescription)"

                        return
                    }


                    guard let httpResponse =
                            response as? HTTPURLResponse else {

                        self?.errorMessage =
                            "Invalid server response."

                        return
                    }


                    guard
                        (200...299).contains(
                            httpResponse.statusCode
                        )
                    else {

                        self?.errorMessage =
                            "Server returned HTTP \(httpResponse.statusCode)."

                        return
                    }


                    guard let data = data else {

                        self?.errorMessage =
                            "No response received."

                        return
                    }


                    do {

                        let result =
                            try JSONDecoder()
                                .decode(
                                    TranscriptionResponse.self,
                                    from: data
                                )


                        if result.success {

                            self?.transcript =
                                result.transcript ?? ""

                        } else {

                            self?.errorMessage =
                                result.error
                                ?? "Transcription failed."
                        }

                    } catch {

                        self?.errorMessage =
                            "Could not decode transcription response: \(error.localizedDescription)"
                    }
                }
            }

        } catch {

            isTranscribing = false

            errorMessage =
                "Could not read recording: \(error.localizedDescription)"
        }
    }


    // =====================================================
    // ASK QUESTION
    // =====================================================

    func askQuestion() {

        let trimmedQuestion =
            question.trimmingCharacters(
                in: .whitespacesAndNewlines
            )

        guard !trimmedQuestion.isEmpty else {

            errorMessage =
                "Please enter a question."

            return
        }

        errorMessage = nil
        isAsking = true


        guard let url =
                URL(
                    string:
                        "\(serverURL)/ask"
                ) else {

            isAsking = false

            errorMessage =
                "Invalid server URL."

            return
        }


        var request =
            URLRequest(url: url)

        request.httpMethod = "POST"

        request.setValue(
            "application/json",
            forHTTPHeaderField:
                "Content-Type"
        )


        let body =
            QuestionRequest(
                question: trimmedQuestion
            )


        do {

            request.httpBody =
                try JSONEncoder()
                    .encode(body)

        } catch {

            isAsking = false

            errorMessage =
                "Could not create request."

            return
        }


        URLSession.shared.dataTask(
            with: request
        ) { [weak self] data, response, error in

            DispatchQueue.main.async {

                self?.isAsking = false


                if let error = error {

                    self?.errorMessage =
                        "Question request failed: \(error.localizedDescription)"

                    return
                }


                guard let httpResponse =
                        response as? HTTPURLResponse else {

                    self?.errorMessage =
                        "Invalid server response."

                    return
                }


                guard
                    (200...299).contains(
                        httpResponse.statusCode
                    )
                else {

                    self?.errorMessage =
                        "Server returned HTTP \(httpResponse.statusCode)."

                    return
                }


                guard let data = data else {

                    self?.errorMessage =
                        "No answer received."

                    return
                }


                do {

                    let result =
                        try JSONDecoder()
                            .decode(
                                AnswerResponse.self,
                                from: data
                            )


                    if result.success {

                        self?.answer =
                            result.answer ?? ""

                    } else {

                        self?.errorMessage =
                            result.error
                            ?? "Question failed."
                    }

                } catch {

                    self?.errorMessage =
                        "Could not decode answer response: \(error.localizedDescription)"
                }
            }

        }
        .resume()
    }
}


// =========================================================
// API RESPONSE MODELS
// =========================================================

struct QuestionRequest: Codable {

    let question: String
}


struct TranscriptionResponse: Codable {

    let success: Bool

    let filename: String?

    let language: String?

    let transcript: String?

    let chunks: Int?

    let faiss_vectors: Int?

    let error: String?
}


struct AnswerResponse: Codable {

    let success: Bool

    let question: String?

    let answer: String?

    let error: String?
}
