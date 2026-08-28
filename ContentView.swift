import SwiftUI

struct ContentView: View {

    @StateObject private var viewModel =
        SpeechAIViewModel()


    var body: some View {

        NavigationStack {

            ScrollView {

                VStack(spacing: 20) {

                    // =================================================
                    // TITLE
                    // =================================================

                    VStack(spacing: 6) {

                        Text("Speech AI")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("Whisper + RAG + Qwen")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }


                    // =================================================
                    // RECORDING BUTTON
                    // =================================================

                    VStack(spacing: 12) {

                        Button {

                            if viewModel.isRecording {

                                viewModel.stopRecording()

                            } else {

                                viewModel.startRecording()
                            }

                        } label: {

                            HStack {

                                Image(
                                    systemName:
                                        viewModel.isRecording
                                        ? "stop.fill"
                                        : "mic.fill"
                                )

                                Text(
                                    viewModel.isRecording
                                    ? "Stop Recording"
                                    : "Start Recording"
                                )
                                .fontWeight(.semibold)
                            }
                            .frame(
                                maxWidth: .infinity
                            )
                            .padding()
                            .background(
                                viewModel.isRecording
                                ? Color.red
                                : Color.blue
                            )
                            .foregroundStyle(.white)
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 14
                                )
                            )
                        }


                        if viewModel.isTranscribing {

                            ProgressView(
                                "Transcribing with Whisper..."
                            )
                        }
                    }


                    // =================================================
                    // TRANSCRIPT
                    // =================================================

                    VStack(
                        alignment: .leading,
                        spacing: 8
                    ) {

                        Text("Transcript")
                            .font(.headline)

                        Text(
                            viewModel.transcript.isEmpty
                            ? "Your transcript will appear here."
                            : viewModel.transcript
                        )
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .padding()
                        .background(
                            Color(.secondarySystemBackground)
                        )
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 12
                            )
                        )
                    }


                    // =================================================
                    // QUESTION
                    // =================================================

                    VStack(
                        alignment: .leading,
                        spacing: 8
                    ) {

                        Text("Ask a Question")
                            .font(.headline)

                        TextField(
                            "Enter your question...",
                            text:
                                $viewModel.question,
                            axis: .vertical
                        )
                        .textFieldStyle(
                            .roundedBorder
                        )
                        .lineLimit(
                            3,
                            reservesSpace: true
                        )


                        Button {

                            viewModel.askQuestion()

                        } label: {

                            HStack {

                                Image(
                                    systemName:
                                        "questionmark.circle.fill"
                                )

                                Text("Ask")

                                    .fontWeight(
                                        .semibold
                                    )
                            }
                            .frame(
                                maxWidth: .infinity
                            )
                            .padding()
                            .background(
                                Color.green
                            )
                            .foregroundStyle(
                                .white
                            )
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: 14
                                )
                            )
                        }
                        .disabled(
                            viewModel.isAsking
                        )


                        if viewModel.isAsking {

                            ProgressView(
                                "Generating answer..."
                            )
                        }
                    }


                    // =================================================
                    // ANSWER
                    // =================================================

                    VStack(
                        alignment: .leading,
                        spacing: 8
                    ) {

                        Text("AI Answer")
                            .font(.headline)

                        Text(
                            viewModel.answer.isEmpty
                            ? "The answer will appear here."
                            : viewModel.answer
                        )
                        .frame(
                            maxWidth: .infinity,
                            alignment: .leading
                        )
                        .padding()
                        .background(
                            Color(.secondarySystemBackground)
                        )
                        .clipShape(
                            RoundedRectangle(
                                cornerRadius: 12
                            )
                        )
                    }


                    // =================================================
                    // ERROR
                    // =================================================

                    if let error =
                        viewModel.errorMessage {

                        Text(error)
                            .font(.footnote)
                            .foregroundStyle(
                                .red
                            )
                            .frame(
                                maxWidth: .infinity,
                                alignment: .leading
                            )
                    }
                }
                .padding()
            }
            .navigationTitle("Speech AI")
        }
    }
}


#Preview {

    ContentView()
}