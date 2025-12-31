//
//  UnifiedIntentEngine.swift
//  LogicGPT
//
//  Intent parsing engine that outputs structured JSON with action and instructions
//

import Foundation

class UnifiedIntentEngine {
    static let shared = UnifiedIntentEngine()
    
    private let apiEndpoint = "https://api.openai.com/v1/chat/completions"
    
    // Model Configuration
    // - Base fallback model: gpt-4o-mini
    //   Used when no fine-tuned model is available; prioritizes schema adherence
    //   and conservative behavior over domain optimization.
    // - Fine-tuned model: Loaded from Config/finetuned_model.txt
    //   Falls back to base model if fine-tuned model not found
    private var model: String {
        if let finetunedModel = ConfigLoader.shared.getFinetunedModelName() {
            #if DEBUG
            print("Using fine-tuned model: \(finetunedModel)")
            #endif
            return finetunedModel
        } else {
            #if DEBUG
            print("Using base model: gpt-4o-mini")
            #endif
            return "gpt-4o-mini"
        }
    }
    
    private let maxRetries = 2
    
    private init() {}
    
    /// Parses user input into structured intent response using fine-tuned GPT model
    /// 
    /// System flow: Natural language → GPT API → Structured JSON (intent + parameters + instructions)
    /// Handles clarification requests by maintaining conversation context
    /// 
    /// - Parameters:
    ///   - input: User's command text
    ///   - lastUserCommand: Previous command for clarification context (optional)
    ///   - completion: Result with UnifiedIntentResponse or error
    func parseIntent(input: String, lastUserCommand: String? = nil, completion: @escaping (Result<UnifiedIntentResponse, UnifiedIntentFailure>) -> Void) {
        // Check API key
        guard let apiKey = ConfigLoader.shared.getOpenAIAPIKey() else {
            completion(.failure(.apiKeyMissing))
            return
        }
        
        // Build conversation context for GPT API
        var messages: [[String: String]] = []
        
        // System prompt defines the intent classification schema and behavior
        messages.append([
            "role": "system",
            "content": UnifiedEnginePrompt.systemPrompt
        ])
        
        // Add context if this is a clarification (maintains conversation history)
        if let lastCommand = lastUserCommand {
            messages.append([
                "role": "assistant",
                "content": "I need clarification on your previous request."
            ])
            messages.append([
                "role": "user",
                "content": "\(lastCommand) \(input)"
            ])
        } else {
            messages.append([
                "role": "user",
                "content": input
            ])
        }
        
        // Make API request
        makeAPIRequest(apiKey: apiKey, messages: messages, retryCount: 0, completion: completion)
    }
    
    /// Makes API request with retry logic for malformed JSON
    private func makeAPIRequest(
        apiKey: String,
        messages: [[String: String]],
        retryCount: Int,
        completion: @escaping (Result<UnifiedIntentResponse, UnifiedIntentFailure>) -> Void
    ) {
        guard let url = URL(string: apiEndpoint) else {
            completion(.failure(.apiUnavailable))
            return
        }
        
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        
        // Build request body
        var requestBody: [String: Any] = [
            "model": model,
            "messages": messages,
            "temperature": 0.5,
            "max_tokens": 500
        ]
        
        // Add JSON response format if supported
        requestBody["response_format"] = ["type": "json_object"]
        
        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
        } catch {
            completion(.failure(.apiUnavailable))
            return
        }
        
        // Perform request
        let task = URLSession.shared.dataTask(with: request) { [weak self] data, response, error in
            guard let self = self else { return }
            
            // Handle network errors
            if let error = error {
                completion(.failure(.networkError(error.localizedDescription)))
                return
            }
            
            // Handle HTTP errors
            if let httpResponse = response as? HTTPURLResponse {
                if httpResponse.statusCode == 429 {
                    completion(.failure(.rateLimitExceeded))
                    return
                }
                if httpResponse.statusCode != 200 {
                    completion(.failure(.apiUnavailable))
                    return
                }
            }
            
            guard let data = data else {
                completion(.failure(.apiUnavailable))
                return
            }
            
            // Parse response
            self.parseAPIResponse(data: data, retryCount: retryCount, messages: messages, apiKey: apiKey, completion: completion)
        }
        
        task.resume()
    }
    
    /// Parses API response with JSON extraction and retry logic
    private func parseAPIResponse(
        data: Data,
        retryCount: Int,
        messages: [[String: String]],
        apiKey: String,
        completion: @escaping (Result<UnifiedIntentResponse, UnifiedIntentFailure>) -> Void
    ) {
        // Get raw response string for debugging
        let rawResponse = String(data: data, encoding: .utf8) ?? ""
        
        // Parse OpenAI response structure
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            // Retry if JSON structure is invalid
            if retryCount < maxRetries {
                var retryMessages = messages
                retryMessages.append([
                    "role": "user",
                    "content": "Please fix the JSON format. Output only valid JSON matching the required schema."
                ])
                makeAPIRequest(apiKey: apiKey, messages: retryMessages, retryCount: retryCount + 1, completion: completion)
            } else {
                completion(.failure(.invalidJSON))
            }
            return
        }
        
        // Extract JSON from content (handle markdown code blocks, whitespace)
        let jsonString = extractJSON(from: content)
        
        guard let jsonData = jsonString.data(using: .utf8),
              let intentResponse = try? JSONDecoder().decode(UnifiedIntentResponse.self, from: jsonData) else {
            // Retry if JSON parsing fails
            if retryCount < maxRetries {
                var retryMessages = messages
                retryMessages.append([
                    "role": "assistant",
                    "content": content
                ])
                retryMessages.append([
                    "role": "user",
                    "content": "Please fix the JSON format. Output only valid JSON matching the required schema."
                ])
                makeAPIRequest(apiKey: apiKey, messages: retryMessages, retryCount: retryCount + 1, completion: completion)
            } else {
                completion(.failure(.invalidJSON))
            }
            return
        }
        
        // Success - create response with rawResponse for debugging
        var responseWithRaw = intentResponse
        responseWithRaw.rawResponse = rawResponse
        completion(.success(responseWithRaw))
    }
    
    /// Extracts JSON from response text (handles markdown code blocks, whitespace)
    private func extractJSON(from text: String) -> String {
        var jsonText = text.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Remove markdown code blocks
        if jsonText.hasPrefix("```json") {
            jsonText = String(jsonText.dropFirst(7))
        } else if jsonText.hasPrefix("```") {
            jsonText = String(jsonText.dropFirst(3))
        }
        
        if jsonText.hasSuffix("```") {
            jsonText = String(jsonText.dropLast(3))
        }
        
        jsonText = jsonText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Find JSON object boundaries
        if let startIndex = jsonText.firstIndex(of: "{"),
           let endIndex = jsonText.lastIndex(of: "}") {
            return String(jsonText[startIndex...endIndex])
        }
        
        return jsonText
    }
}

