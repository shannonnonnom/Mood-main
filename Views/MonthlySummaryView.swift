//
//  MonthlySummaryView.swift
//  Mood
//
//  Created by Zih Syuan Kuo on 2025/11/16.
//

import SwiftUI
import Charts

struct MonthlySummaryView: View {
    @ObservedObject var dataManager = EmotionDataManager.shared
    @State private var selectedMonth = Date()
    
    
    @State private var typedMessage: String = ""
    @State private var typingTimer: Timer?
    @State private var isTyping = false
    
    private var monthStart: Date {
        Calendar.current.date(from: Calendar.current.dateComponents([.year, .month], from: selectedMonth)) ?? selectedMonth
    }
    
    private var fullMessage: String {
        dataManager.smallMessage(for: monthStart)
    }
    
    var body: some View {
        ZStack {
           
            Image("CalendarBackground-4")
                .resizable()
                .scaledToFill()
                .containerRelativeFrame(.horizontal)
                .ignoresSafeArea()
                .overlay(
                    Color.white.opacity(0.40).ignoresSafeArea()
                )
            
            VStack(spacing: 16) {
               
                HStack {
                    Text("Select Month")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Menu(monthStart.monthString()) {
                        ForEach(monthOptions, id: \.self) { month in
                            Button(month.monthString()) {
                                selectedMonth = month
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
                
               
                Text(typedMessage)
                    .font(.title3.weight(.semibold))
                    .foregroundColor(Color(red: 0.46, green: 0.78, blue: 0.64))
                    .multilineTextAlignment(.leading)
                    .lineSpacing(2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 4)
                    .onChange(of: fullMessage) { _ in
                        startTypingAnimation()
                    }
                
              
                VStack(spacing: 0) {
                    MoodChartView(month: monthStart)
                        .frame(height: 300)
                        .padding(12)
                }
                .frame(maxWidth: 640)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.black.opacity(0.18))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .stroke(Color.white.opacity(0.22), lineWidth: 0.6)
                )
                .shadow(color: Color.black.opacity(0.18), radius: 10, x: 0, y: 6)
                .padding(.horizontal, 16)
                
                Spacer(minLength: 24)
            }
            .navigationTitle("Monthly Summary")
            .onAppear {
                normalizeSelectedMonth()
                startTypingAnimation()
            }
            .onChange(of: selectedMonth) { _ in
                normalizeSelectedMonth()
                startTypingAnimation()
            }
            .onDisappear {
                stopTypingAnimation()
            }
        }
    }
    
    private var monthOptions: [Date] {
        let cal = Calendar.current
        let now = Date()
        let startOfThisMonth = cal.date(from: cal.dateComponents([.year, .month], from: now)) ?? now
        return (0..<24).compactMap { offset in
            cal.date(byAdding: .month, value: -offset, to: startOfThisMonth)
        }.reversed()
    }
    
    private func normalizeSelectedMonth() {
        let cal = Calendar.current
        if let normalized = cal.date(from: cal.dateComponents([.year, .month], from: selectedMonth)) {
            if normalized != selectedMonth {
                selectedMonth = normalized
            }
        }
    }
    
    // MARK: - Typing animation
    
    private func startTypingAnimation(characterInterval: TimeInterval = 0.028, initialDelay: TimeInterval = 0.15) {
        stopTypingAnimation()
        typedMessage = ""
        isTyping = true
        
        let message = fullMessage
        guard !message.isEmpty else {
            isTyping = false
            return
        }
        
        var index = 0
       
        typingTimer = Timer.scheduledTimer(withTimeInterval: characterInterval, repeats: true) { timer in
            if index < message.count {
                let nextIndex = message.index(message.startIndex, offsetBy: index + 1)
                let substring = String(message[..<nextIndex])
                typedMessage = substring
                index += 1
            } else {
                isTyping = false
                timer.invalidate()
                typingTimer = nil
            }
        }
        
        typingTimer?.tolerance = characterInterval * 0.2
      
        typingTimer?.invalidate()
        DispatchQueue.main.asyncAfter(deadline: .now() + initialDelay) {
           
            var idx = 0
            typingTimer = Timer.scheduledTimer(withTimeInterval: characterInterval, repeats: true) { timer in
                if idx < message.count {
                    let nextIndex = message.index(message.startIndex, offsetBy: idx + 1)
                    typedMessage = String(message[..<nextIndex])
                    idx += 1
                } else {
                    isTyping = false
                    timer.invalidate()
                    typingTimer = nil
                }
            }
            typingTimer?.tolerance = characterInterval * 0.2
            RunLoop.main.add(typingTimer!, forMode: .common)
        }
    }
    
    private func stopTypingAnimation() {
        typingTimer?.invalidate()
        typingTimer = nil
        isTyping = false
    }
}

struct MoodChartView: View {
    var month: Date
    @ObservedObject var dataManager = EmotionDataManager.shared
    
    var body: some View {
        let summary = dataManager.monthlySummary(for: month)
        
        Chart {
            ForEach(EmotionType.allCases, id: \.self) { emotion in
                BarMark(
                    x: .value("Emotion", emotion.rawValue.capitalized),
                    y: .value("Percentage", summary[emotion] ?? 0)
                )
                .foregroundStyle(emotion.color.gradient)
                .annotation(position: .top) {
                    let value = summary[emotion] ?? 0
                    Text("\(Int(value))%")
                        .font(.caption)
                        .foregroundColor(.white)
                        .opacity(value > 0 ? 1 : 0)
                        .animation(.easeInOut(duration: 0.4), value: value)
                }
            }
        }
       
        .chartXAxis {
            AxisMarks { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.22))
                AxisTick(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.65))
                AxisValueLabel {
                    if let str = value.as(String.self) {
                        Text(str).foregroundColor(.white)
                    }
                }
            }
        }
     
        .chartYAxis {
            AxisMarks(position: .leading) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.22))
                AxisTick(stroke: StrokeStyle(lineWidth: 0.5))
                    .foregroundStyle(Color.white.opacity(0.65))
                AxisValueLabel {
                    if let num = value.as(Double.self) {
                        Text("\(Int(num))").foregroundColor(.white)
                    }
                }
            }
        }
        
        .chartYAxisLabel(position: .automatic, alignment: .center) {
            Text("Mood %").foregroundColor(.white)
        }
        .chartXAxisLabel(position: .automatic, alignment: .center) {
            Text("Emotion").foregroundColor(.white)
        }
        .padding(.vertical, 8)
        .animation(.easeInOut(duration: 0.5), value: summary)
    }
}
