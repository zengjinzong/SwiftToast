//
//  SwiftToastView.swift
//  Daniele Boscolo
//
//  Created by damboscolo on 04/04/17.
//  Copyright © 2017 Daniele Boscolo. All rights reserved.
//

import UIKit

public protocol SwiftToastViewProtocol: AnyObject {
    func nib() -> SwiftToastViewProtocol?
    func configure(with toast: SwiftToastProtocol)
}

class SwiftToastView: UIView, SwiftToastViewProtocol {
    private enum Layout {
        static let horizontalPadding: CGFloat = 16.0
        static let stackSpacing: CGFloat = 16.0
        static let compactVerticalPadding: CGFloat = 2.0
        static let defaultTopPadding: CGFloat = 25.0
        static let defaultBottomPadding: CGFloat = 16.0
    }

    private let contentView = UIView()
    private let stackView = UIStackView()
    private let titleLabel = UILabel()
    private let imageView = UIImageView()

    private var viewTopConstraint: NSLayoutConstraint!
    private var viewBottomConstraint: NSLayoutConstraint!
    private var viewMinimumHeightConstraint: NSLayoutConstraint!

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupView()
    }

    required init?(coder: NSCoder) {
        super.init(coder: coder)
        setupView()
    }

    func nib() -> SwiftToastViewProtocol? {
        return SwiftToastView()
    }

    private func setupView() {
        backgroundColor = .red

        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.backgroundColor = .clear
        addSubview(contentView)

        stackView.translatesAutoresizingMaskIntoConstraints = false
        stackView.axis = .horizontal
        stackView.alignment = .top
        stackView.spacing = Layout.stackSpacing
        contentView.addSubview(stackView)

        imageView.contentMode = .top
        imageView.isHidden = true
        imageView.setContentHuggingPriority(.required, for: .horizontal)
        imageView.setContentCompressionResistancePriority(.required, for: .horizontal)

        titleLabel.numberOfLines = 0
        titleLabel.textColor = .white
        titleLabel.font = .systemFont(ofSize: 22.0)

        stackView.addArrangedSubview(imageView)
        stackView.addArrangedSubview(titleLabel)

        viewTopConstraint = stackView.topAnchor.constraint(equalTo: contentView.topAnchor, constant: Layout.defaultTopPadding)
        viewBottomConstraint = contentView.bottomAnchor.constraint(equalTo: stackView.bottomAnchor, constant: Layout.defaultBottomPadding)
        viewMinimumHeightConstraint = contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 0.0)

        NSLayoutConstraint.activate([
            contentView.topAnchor.constraint(equalTo: topAnchor),
            contentView.leadingAnchor.constraint(equalTo: leadingAnchor),
            trailingAnchor.constraint(equalTo: contentView.trailingAnchor),
            bottomAnchor.constraint(equalTo: contentView.bottomAnchor),

            stackView.leadingAnchor.constraint(equalTo: contentView.leadingAnchor, constant: Layout.horizontalPadding),
            contentView.trailingAnchor.constraint(equalTo: stackView.trailingAnchor, constant: Layout.horizontalPadding),

            viewTopConstraint,
            viewBottomConstraint,
            viewMinimumHeightConstraint
        ])
    }

    func configure(with toast: SwiftToastProtocol) {
        guard let toast = toast as? SwiftToast else {
            return
        }

        titleLabel.text = toast.text
        titleLabel.textAlignment = toast.textAlignment
        titleLabel.textColor = toast.textColor
        titleLabel.font = toast.font

        backgroundColor = toast.backgroundColor
        isUserInteractionEnabled = toast.isUserInteractionEnabled
        viewMinimumHeightConstraint.constant = toast.minimumHeight ?? 0.0

        imageView.image = toast.image
        imageView.isHidden = toast.image == nil

        switch toast.style {
        case .statusBar, .belowNavigationBar:
            viewTopConstraint.constant = Layout.compactVerticalPadding
            viewBottomConstraint.constant = Layout.compactVerticalPadding
        default:
            viewTopConstraint.constant = Layout.defaultTopPadding
            viewBottomConstraint.constant = Layout.defaultBottomPadding
        }
    }
}
