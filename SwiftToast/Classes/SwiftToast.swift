//
//  SwiftToast.swift
//  SwiftToast
//
//  Created by Daniele Boscolo on 05/04/17.
//  Copyright © 2017 Daniele Boscolo. All rights reserved.
//

import UIKit

public protocol SwiftToastDelegate {
    func swiftToastDidTouchUpInside(_ swiftToast: SwiftToastProtocol)
    func swiftToast(_ swiftToast: SwiftToastProtocol, presentedWith height: CGFloat)
    func swiftToastDismissed(_ swiftToast: SwiftToastProtocol)
}

// Make SwiftToastDelegate as optional functions
public extension SwiftToastDelegate {
    func swiftToastDidTouchUpInside(_ swiftToast: SwiftToastProtocol) {}
    func swiftToast(_ swiftToast: SwiftToastProtocol, presentedWith height: CGFloat) {}
    func swiftToastDismissed(_ swiftToast: SwiftToastProtocol) {}
}

public enum SwiftToastStyle {
    case navigationBar
    case statusBar
    case bottomToTop
    case belowNavigationBar
}

public protocol SwiftToastProtocol {
    var duration: Double? { get set }
    var minimumHeight: CGFloat? { get set }
    var aboveStatusBar: Bool { get set }
    var statusBarStyle: UIStatusBarStyle { get set }
    var isUserInteractionEnabled: Bool { get set }
    var target: SwiftToastDelegate? { get set }
    var style: SwiftToastStyle { get set }
}

public class SwiftToast: SwiftToastProtocol {
    public var text: String
    public var textAlignment: NSTextAlignment
    public var image: UIImage?
    public var backgroundColor: UIColor
    public var textColor: UIColor
    public var font: UIFont
    public var duration: Double?
    public var minimumHeight: CGFloat?
    public var statusBarStyle: UIStatusBarStyle
    public var aboveStatusBar: Bool
    public var isUserInteractionEnabled: Bool
    public var target: SwiftToastDelegate?
    public var style: SwiftToastStyle

    public static var defaultValue = SwiftToast()

    init() {
        text = ""
        textAlignment = .center
        image = nil
        backgroundColor = .red
        textColor = .white
        font = .boldSystemFont(ofSize: 14.0)
        duration = 2.0
        minimumHeight = nil
        statusBarStyle = .lightContent
        aboveStatusBar = false
        isUserInteractionEnabled = true
        target = nil
        style = .navigationBar
    }

    public init(text: String? = nil,
                textAlignment: NSTextAlignment? = nil,
                image: UIImage? = nil,
                backgroundColor: UIColor? = nil,
                textColor: UIColor? = nil,
                font: UIFont? = nil,
                duration: Double? = 0.0,
                minimumHeight: CGFloat? = nil,
                statusBarStyle: UIStatusBarStyle? = nil,
                aboveStatusBar: Bool? = nil,
                isUserInteractionEnabled: Bool? = nil,
                target: SwiftToastDelegate? = nil,
                style: SwiftToastStyle? = nil) {
        let defaults = SwiftToast.defaultValue

        self.text = text ?? defaults.text
        self.textAlignment = textAlignment ?? defaults.textAlignment
        self.image = image ?? defaults.image
        self.backgroundColor = backgroundColor ?? defaults.backgroundColor
        self.textColor = textColor ?? defaults.textColor
        self.font = font ?? defaults.font
        self.duration = duration == 0 ? defaults.duration : duration
        self.minimumHeight = minimumHeight
        self.statusBarStyle = statusBarStyle ?? defaults.statusBarStyle
        self.aboveStatusBar = aboveStatusBar ?? defaults.aboveStatusBar
        self.isUserInteractionEnabled = isUserInteractionEnabled ?? defaults.isUserInteractionEnabled
        self.target = target ?? defaults.target
        self.style = style ?? defaults.style
    }
}

open class SwiftToastController {
    private enum Layout {
        static let navigationBarHeight: CGFloat = 64.0
        static let statusBarHeight: CGFloat = 20.0
        static let expandedBelowNavigationBarHeight: CGFloat = 1000.0
        static let animationDuration: TimeInterval = 0.3
    }

    public static var shared = SwiftToastController()

    private var toastView: SwiftToastViewProtocol?
    private var toastViewHeightConstraint: NSLayoutConstraint?
    private var positionConstraint: NSLayoutConstraint?
    private var hideTimer = Timer()
    private var currentToast: SwiftToastProtocol = SwiftToast()
    private var delegate: SwiftToastDelegate?
    private var applicationStatusBarStyle: UIStatusBarStyle = UIApplication.shared.statusBarStyle

    private var keyWindow: UIWindow? {
        if #available(iOS 13.0, *) {
            return UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .flatMap { $0.windows }
                .first(where: { $0.isKeyWindow })
        }
        return UIApplication.shared.keyWindow
    }

    private var toastContainerView: UIView? {
        return toastView as? UIView
    }

    private var animationDuration: TimeInterval {
        return Layout.animationDuration
    }

    private var highlightedWindowLevel: UIWindow.Level {
        return .statusBar + 1
    }

    private init() {}

    // MARK: - Setup

    private func installToastView(_ newToastView: SwiftToastViewProtocol) {
        removeToastView()
        toastView = newToastView.nib()

        guard let keyWindow = keyWindow, let toastView = toastContainerView else {
            return
        }

        keyWindow.addSubview(toastView)

        NSLayoutConstraint.activate(makeConstraints(for: toastView, in: keyWindow))
        keyWindow.layoutIfNeeded()

        if currentToast.isUserInteractionEnabled {
            toastView.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(handleToastTap(_:))))
        }
    }

    private func makeConstraints(for toastView: UIView, in keyWindow: UIWindow) -> [NSLayoutConstraint] {
        toastView.translatesAutoresizingMaskIntoConstraints = false

        let leadingConstraint = toastView.leadingAnchor.constraint(equalTo: keyWindow.leadingAnchor)
        let trailingConstraint = toastView.trailingAnchor.constraint(equalTo: keyWindow.trailingAnchor)

        switch currentToast.style {
        case .navigationBar:
            toastViewHeightConstraint = toastView.heightAnchor.constraint(greaterThanOrEqualToConstant: Layout.navigationBarHeight)
            positionConstraint = toastView.topAnchor.constraint(equalTo: keyWindow.topAnchor, constant: -hiddenOffset(for: .navigationBar))
        case .statusBar:
            toastViewHeightConstraint = toastView.heightAnchor.constraint(equalToConstant: Layout.statusBarHeight)
            positionConstraint = toastView.topAnchor.constraint(equalTo: keyWindow.topAnchor, constant: -hiddenOffset(for: .statusBar))
        case .bottomToTop:
            toastViewHeightConstraint = toastView.heightAnchor.constraint(greaterThanOrEqualToConstant: Layout.navigationBarHeight)
            positionConstraint = toastView.bottomAnchor.constraint(equalTo: keyWindow.bottomAnchor, constant: hiddenOffset(for: .bottomToTop))
        case .belowNavigationBar:
            toastViewHeightConstraint = toastView.heightAnchor.constraint(lessThanOrEqualToConstant: 0.0)
            positionConstraint = toastView.topAnchor.constraint(equalTo: keyWindow.topAnchor, constant: Layout.navigationBarHeight)
        }

        return [leadingConstraint, trailingConstraint, positionConstraint, toastViewHeightConstraint].compactMap { $0 }
    }

    private func hiddenOffset(for style: SwiftToastStyle) -> CGFloat {
        switch style {
        case .statusBar:
            return Layout.statusBarHeight
        case .belowNavigationBar:
            return 0.0
        default:
            return Layout.navigationBarHeight
        }
    }

    private func removeToastView() {
        toastContainerView?.removeFromSuperview()
        toastView = nil
        toastViewHeightConstraint = nil
        positionConstraint = nil
    }

    // MARK: - Actions

    @objc private func handleToastTap(_ sender: UIGestureRecognizer) {
        dismiss(true, completion: nil)
        delegate?.swiftToastDidTouchUpInside(currentToast)
    }

    @objc private func handleHideTimer(_ timer: Timer) {
        let animated = (timer.userInfo as? Bool) ?? false
        dismiss(animated, completion: nil)
    }

    // MARK: - Presentation

    private func updateStatusBar(for presentingToast: Bool) {
        guard presentingToast else {
            keyWindow?.windowLevel = .normal
            UIApplication.shared.statusBarStyle = applicationStatusBarStyle
            return
        }

        applicationStatusBarStyle = UIApplication.shared.statusBarStyle

        switch currentToast.style {
        case .navigationBar:
            if currentToast.aboveStatusBar {
                keyWindow?.windowLevel = highlightedWindowLevel
            } else {
                UIApplication.shared.statusBarStyle = currentToast.statusBarStyle
            }
        case .statusBar:
            keyWindow?.windowLevel = highlightedWindowLevel
        case .bottomToTop, .belowNavigationBar:
            break
        }
    }

    private func updateToastPosition(for presentingToast: Bool) {
        guard toastContainerView != nil else {
            return
        }

        if presentingToast {
            switch currentToast.style {
            case .belowNavigationBar:
                toastViewHeightConstraint?.constant = Layout.expandedBelowNavigationBarHeight
            default:
                positionConstraint?.constant = 0.0
            }
        } else {
            switch currentToast.style {
            case .bottomToTop:
                positionConstraint?.constant = hiddenOffset(for: .bottomToTop)
            case .belowNavigationBar:
                toastViewHeightConstraint?.constant = 0.0
            default:
                positionConstraint?.constant = -hiddenOffset(for: currentToast.style)
            }
        }

        keyWindow?.layoutIfNeeded()
    }

    private func notifyPresentedHeightIfNeeded() {
        guard let toastView = toastContainerView else {
            return
        }

        delegate?.swiftToast(currentToast, presentedWith: toastView.frame.size.height)
    }

    private func scheduleAutoDismissIfNeeded(duration: Double?, animated: Bool) {
        guard let duration = duration else {
            return
        }

        hideTimer = Timer.scheduledTimer(timeInterval: duration,
                                         target: self,
                                         selector: #selector(handleHideTimer(_:)),
                                         userInfo: animated,
                                         repeats: false)
    }

    func present(_ toast: SwiftToastProtocol, swiftToastView: SwiftToastViewProtocol, animated: Bool) {
        dismiss(animated) {
            self.currentToast = toast
            self.delegate = toast.target
            self.installToastView(swiftToastView)
            self.toastView?.configure(with: toast)
            self.keyWindow?.layoutIfNeeded()

            UIView.animate(withDuration: animated ? self.animationDuration : 0.0, delay: 0.0, options: .curveEaseOut, animations: {
                self.updateToastPosition(for: true)
                self.updateStatusBar(for: true)
                self.notifyPresentedHeightIfNeeded()
            }, completion: { finished in
                if finished {
                    self.scheduleAutoDismissIfNeeded(duration: toast.duration, animated: animated)
                }
            })
        }
    }

    func dismiss(_ animated: Bool, completion: (() -> Void)? = nil) {
        guard toastContainerView != nil else {
            completion?()
            return
        }

        hideTimer.invalidate()

        UIView.animate(withDuration: animated ? animationDuration : 0.0, delay: 0.0, options: .curveEaseOut, animations: {
            self.updateToastPosition(for: false)
            self.delegate?.swiftToastDismissed(self.currentToast)
        }, completion: { finished in
            if finished {
                self.updateStatusBar(for: false)
                self.removeToastView()
                completion?()
            }
        })
    }
}
