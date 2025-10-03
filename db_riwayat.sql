-- phpMyAdmin SQL Dump
-- version 5.2.1
-- https://www.phpmyadmin.net/
--
-- Host: 127.0.0.1
-- Generation Time: Jul 08, 2025 at 05:26 AM
-- Server version: 10.4.32-MariaDB
-- PHP Version: 8.2.12

SET SQL_MODE = "NO_AUTO_VALUE_ON_ZERO";
START TRANSACTION;
SET time_zone = "+00:00";


/*!40101 SET @OLD_CHARACTER_SET_CLIENT=@@CHARACTER_SET_CLIENT */;
/*!40101 SET @OLD_CHARACTER_SET_RESULTS=@@CHARACTER_SET_RESULTS */;
/*!40101 SET @OLD_COLLATION_CONNECTION=@@COLLATION_CONNECTION */;
/*!40101 SET NAMES utf8mb4 */;

--
-- Database: `db_riwayat`
--

-- --------------------------------------------------------

--
-- Table structure for table `history`
--

CREATE TABLE `history` (
  `id` int(11) NOT NULL,
  `imageUrl` varchar(255) NOT NULL,
  `prediction` varchar(100) NOT NULL,
  `confidence` float NOT NULL,
  `date` datetime NOT NULL,
  `user_id` int(11) DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `history`
--

INSERT INTO `history` (`id`, `imageUrl`, `prediction`, `confidence`, `date`, `user_id`) VALUES
(76, 'uploaded\\178fe4d20dce4924bdb8bdc72c924a4e_scaled_Corn_Health_1.jpg', 'Daun sehat', 0.999999, '2025-07-06 17:04:00', 10),
(77, 'uploaded\\5859b5fae30e4ba4b6d70d550e42f7f9_scaled_Corn_Blight_1.jpg', 'Hawar daun', 0.878744, '2025-07-06 17:07:01', 10),
(78, 'uploaded\\3b6f6d3711a44a7ebc6c3577f9034d2a_scaled_Corn_Blight_1.jpg', 'Hawar daun', 0.878744, '2025-07-06 17:18:47', 11),
(79, 'uploaded\\70758329d7e940488259c63c7318db0f_scaled_Corn_Common_Rust_2.jpg', 'Karat daun', 0.99318, '2025-07-06 17:19:02', 11);

-- --------------------------------------------------------

--
-- Table structure for table `users`
--

CREATE TABLE `users` (
  `id` int(11) NOT NULL,
  `username` varchar(50) NOT NULL,
  `email` varchar(120) NOT NULL,
  `password_hash` varchar(255) NOT NULL,
  `nama_lengkap` varchar(100) NOT NULL,
  `role` enum('user','admin') NOT NULL DEFAULT 'user',
  `tanggal_dibuat` timestamp NOT NULL DEFAULT current_timestamp()
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci;

--
-- Dumping data for table `users`
--

INSERT INTO `users` (`id`, `username`, `email`, `password_hash`, `nama_lengkap`, `role`, `tanggal_dibuat`) VALUES
(10, 'Admin', 'admin@gmail.com', '$2y$10$epVin2Z0vEKTiG7I9uH/juwvigUxb.3L/2oKltFs2MBNwcDQqndPO', 'ADMIN', 'admin', '2025-06-29 10:19:16'),
(11, 'Ummii', 'Umi@gmail.com', '$2b$12$kiPTeB.QV30EpZW0NaQQ0eI.fFNqabziM5orOAxV19ot4jh/7oUDS', 'Hidayatul Ummi', 'user', '2025-07-06 10:18:06');

--
-- Indexes for dumped tables
--

--
-- Indexes for table `history`
--
ALTER TABLE `history`
  ADD PRIMARY KEY (`id`),
  ADD KEY `user_id` (`user_id`);

--
-- Indexes for table `users`
--
ALTER TABLE `users`
  ADD PRIMARY KEY (`id`),
  ADD UNIQUE KEY `username` (`username`),
  ADD UNIQUE KEY `email` (`email`);

--
-- AUTO_INCREMENT for dumped tables
--

--
-- AUTO_INCREMENT for table `history`
--
ALTER TABLE `history`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=80;

--
-- AUTO_INCREMENT for table `users`
--
ALTER TABLE `users`
  MODIFY `id` int(11) NOT NULL AUTO_INCREMENT, AUTO_INCREMENT=12;

--
-- Constraints for dumped tables
--

--
-- Constraints for table `history`
--
ALTER TABLE `history`
  ADD CONSTRAINT `history_ibfk_1` FOREIGN KEY (`user_id`) REFERENCES `users` (`id`) ON DELETE SET NULL;
COMMIT;

/*!40101 SET CHARACTER_SET_CLIENT=@OLD_CHARACTER_SET_CLIENT */;
/*!40101 SET CHARACTER_SET_RESULTS=@OLD_CHARACTER_SET_RESULTS */;
/*!40101 SET COLLATION_CONNECTION=@OLD_COLLATION_CONNECTION */;
