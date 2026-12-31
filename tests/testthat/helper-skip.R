
# the python packages that 'reticulate' installs in a temporary environment, if no Python configuration is selected. They are declared
# before the first use of Python, because the helper functions of this file start Python before the 'fastglcm' R6 class does
if (rlang::is_installed("reticulate", version = "1.41.0")) reticulate::py_require(c("numpy", "opencv-python-headless"))


#.......................................
# skip a test if python is not available      [ see: https://github.com/rstudio/reticulate/tree/master/tests/testthat ]
#.......................................

skip_test_if_no_python <- function() {

  testthat::skip_on_cran()             # the first use of Python can download Python and its modules

  if (!rlang::is_installed("reticulate", version = "1.41.0")) testthat::skip("The 'reticulate' R package (>= 1.41.0) is not available for testing")

  if (!isTRUE(try(reticulate::py_available(initialize = TRUE), silent = TRUE)))
    testthat::skip("Python bindings not available for testing")
}


#................................................................
# helper function to skip tests if we don't have the 'foo' module
#................................................................

skip_test_if_no_module <- function(MODULE) {                        # MODULE is of type character string ( length(MODULE) >= 1 )

  module_exists <- vapply(MODULE, function(x) isTRUE(try(reticulate::py_module_available(x), silent = TRUE)), logical(1))

  if (!all(module_exists)) {

    testthat::skip(paste0(paste(MODULE[!module_exists], collapse = ", "), " is not available for testthat-testing"))
  }
}


#..................................................................................................................
# GLCM features of an image computed pixel by pixel in base R, to compare with the output of the package.
# The second pixel of each pixel pair is the pixel (row + offset[1], column + offset[2]), and outside of the image
# the nearest pixel of the image. The window of a pixel close to the border includes only the pixels of the image.
#..................................................................................................................

glcm_base_r <- function(img, offset, levels = 8, kernel_size = 5) {

  n_row = nrow(img)
  n_col = ncol(img)
  level_1 = floor(img / (256 / levels))
  rows_2 = pmin(pmax(seq_len(n_row) + offset[1], 1), n_row)
  cols_2 = pmin(pmax(seq_len(n_col) + offset[2], 1), n_col)
  level_2 = level_1[rows_2, cols_2, drop = FALSE]

  half = kernel_size %/% 2
  i_idx = matrix(0:(levels - 1), levels, levels)                # level of the first pixel
  j_idx = t(i_idx)                                              # level of the second pixel
  nams = c('mean', 'std', 'contrast', 'dissimilarity', 'homogeneity', 'ASM', 'energy', 'max', 'entropy')
  out = lapply(nams, function(x) matrix(0, n_row, n_col))
  names(out) = nams

  for (r in seq_len(n_row)) {
    for (cl in seq_len(n_col)) {
      rr = max(1, r - half):min(n_row, r + half)
      cc = max(1, cl - half):min(n_col, cl + half)
      P = table(factor(level_1[rr, cc], levels = 0:(levels - 1)), factor(level_2[rr, cc], levels = 0:(levels - 1)))
      P = matrix(as.numeric(P), levels, levels)
      MEAN = sum(P * i_idx) / levels^2
      pnorm = P / sum(P) + 1 / kernel_size^2
      out$mean[r, cl] = MEAN
      out$std[r, cl] = sqrt(sum((P * i_idx - MEAN)^2))
      out$contrast[r, cl] = sum(P * (i_idx - j_idx)^2)
      out$dissimilarity[r, cl] = sum(P * abs(i_idx - j_idx))
      out$homogeneity[r, cl] = sum(P / (1 + (i_idx - j_idx)^2))
      out$ASM[r, cl] = sum(P^2)
      out$energy[r, cl] = sqrt(sum(P^2))
      out$max[r, cl] = max(P)
      out$entropy[r, cl] = sum(-pnorm * log(pnorm))
    }
  }

  out
}
