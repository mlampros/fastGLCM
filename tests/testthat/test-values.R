

#...........................................
# a small part of the image used in the tests
#...........................................

im_small = floor(im[101:130, 201:236])

# the pixel (row offset, column offset) that is paired with each pixel, for the angles of the tests
offsets = list('0' = c(0, 1), '45' = c(-1, 1), '90' = c(-1, 0), '135' = c(-1, -1), '180' = c(0, -1), '270' = c(1, 0))


testthat::test_that("all GLCM features are the same as the ones computed pixel by pixel in base R, for six angles", {

  for (ANGLE in names(offsets)) {

    res = fastGLCM_Rcpp(data = im_small, methods = methods, levels = 8, kernel_size = 5, distance = 1.0, angle = as.numeric(ANGLE), threads = 1)
    expected = glcm_base_r(im_small, offset = offsets[[ANGLE]], levels = 8, kernel_size = 5)

    for (METHOD in methods) {
      testthat::expect_equal(res[[METHOD]], expected[[METHOD]], tolerance = 1e-8, info = paste('angle', ANGLE, 'method', METHOD))
    }
  }
})


testthat::test_that("the features are correct for a distance of 2 pixels, 16 levels and a kernel of size 3", {

  res = fastGLCM_Rcpp(data = im_small, methods = methods, levels = 16, kernel_size = 3, distance = 2.0, angle = 45.0, threads = 1)
  expected = glcm_base_r(im_small, offset = c(-1, 1), levels = 16, kernel_size = 3)          # 2 * cos(45 degrees) = 1.41, which is rounded to 1 pixel

  for (METHOD in methods) testthat::expect_equal(res[[METHOD]], expected[[METHOD]], tolerance = 1e-8, info = METHOD)

  res = fastGLCM_Rcpp(data = im_small, methods = 'contrast', levels = 16, kernel_size = 3, distance = 2.0, angle = 0.0, threads = 1)
  expected = glcm_base_r(im_small, offset = c(0, 2), levels = 16, kernel_size = 3)

  testthat::expect_equal(res$contrast, expected$contrast, tolerance = 1e-8)
})


testthat::test_that("the diagonal angles differ from the horizontal one and don't pair a pixel with itself", {

  res_0 = fastGLCM_Rcpp(data = im_small, methods = 'contrast', angle = 0.0)$contrast
  res_45 = fastGLCM_Rcpp(data = im_small, methods = 'contrast', angle = 45.0)$contrast
  res_135 = fastGLCM_Rcpp(data = im_small, methods = 'contrast', angle = 135.0)$contrast

  testthat::expect_false( isTRUE(all.equal(res_0, res_45)) )
  testthat::expect_true( max(res_135) > 0 )
})


testthat::test_that("the output is the same for one and for two threads", {

  testthat::expect_identical( fastGLCM_Rcpp(data = im_small, methods = methods, threads = 1), fastGLCM_Rcpp(data = im_small, methods = methods, threads = 2) )
})


testthat::test_that("invalid input gives an error or a warning", {

  im_na = im_small
  im_na[2, 3] = NA

  testthat::expect_error( fastGLCM_Rcpp(data = im_na, methods = 'mean'), "missing values" )
  testthat::expect_error( fastGLCM_Rcpp(data = im_small, methods = 'mean', levels = 300), "levels" )
  testthat::expect_error( fastGLCM_Rcpp(data = im_small, methods = 'mean', kernel_size = 0), "kernel_size" )
  testthat::expect_error( fastGLCM_Rcpp(data = im_small, methods = 'mean', angle = NA_real_), "angle" )
  testthat::expect_error( fastGLCM_Rcpp(data = im_small, methods = 'mean', distance = Inf), "distance" )
  testthat::expect_warning( fastGLCM_Rcpp(data = im_small / 255, methods = 'mean'), "between 0 and 1" )
  testthat::expect_silent( fastGLCM_Rcpp(data = matrix(0, 10, 10), methods = 'mean') )
})


testthat::test_that("the 'dir_save' parameter saves the features and gives an error if the directory does not exist", {

  testthat::expect_error( fastGLCM_Rcpp(data = im_small, methods = 'mean', dir_save = file.path(tempdir(), 'this_directory_does_not_exist')), "dir_save" )

  dir_csv = tempfile()
  dir.create(dir_csv)
  on.exit(unlink(dir_csv, recursive = TRUE))

  res = fastGLCM_Rcpp(data = im_small, methods = methods, dir_save = dir_csv)
  in_memory = fastGLCM_Rcpp(data = im_small, methods = methods)

  testthat::expect_identical( length(res), 0L )
  testthat::expect_setequal( list.files(dir_csv), paste0(methods, '.csv') )

  saved = as.matrix(utils::read.csv(file.path(dir_csv, 'contrast.csv'), header = FALSE))
  testthat::expect_equal( unname(saved), in_memory$contrast, tolerance = 1e-6 )
})


#..........................................................
# the python code of the 'fastglcm' R6 class (not on CRAN)
#..........................................................

# without the pixels close to the border of the image, where the convolutions of Armadillo and OpenCV differ
inner_part = function(x, border = 4) x[(border + 1):(nrow(x) - border), (border + 1):(ncol(x) - border)]


testthat::test_that("the 'fastglcm' R6 class and the 'fastGLCM_Rcpp' function return the same features away from the border of the image", {

  skip_test_if_no_python()
  skip_test_if_no_module(c('numpy', 'cv2'))

  init = fastglcm$new()

  for (ANGLE in c(0, 30, 45, 90, 135, 200)) {
    for (DISTANCE in c(1, 2)) {

      res = fastGLCM_Rcpp(data = im_small, methods = methods, levels = 8, kernel_size = 5, distance = DISTANCE, angle = ANGLE)

      for (METHOD in c('mean', 'std', 'contrast', 'dissimilarity', 'homogeneity', 'max', 'entropy')) {
        res_py = init$GLCM_compute(img = im_small, method = METHOD, levels = 8, ks = 5, distance = DISTANCE, angle = ANGLE)
        testthat::expect_equal(inner_part(res[[METHOD]]), inner_part(res_py), tolerance = 1e-4, info = paste('angle', ANGLE, 'distance', DISTANCE, 'method', METHOD))
      }

      res_py = init$GLCM_compute(img = im_small, method = 'ASM_Energy', levels = 8, ks = 5, distance = DISTANCE, angle = ANGLE)
      testthat::expect_equal(inner_part(res$ASM), inner_part(res_py[[1]]), tolerance = 1e-4)
      testthat::expect_equal(inner_part(res$energy), inner_part(res_py[[2]]), tolerance = 1e-4)
    }
  }
})


testthat::test_that("the 'fastglcm' R6 class works with the default parameters and with a big kernel, and does not run the example of the python file", {

  skip_test_if_no_python()
  skip_test_if_no_module(c('numpy', 'cv2'))

  init = fastglcm$new()

  res = init$GLCM_compute(img = im_small, method = 'mean')
  testthat::expect_identical( dim(res), dim(im_small) )

  # a kernel of size 17 covers 17 * 17 = 289 pixels, which is more than an 8-bit integer can count
  res_max = init$GLCM_compute(img = matrix(100, 40, 40), method = 'max', ks = 17)
  testthat::expect_equal( max(res_max), 289 )

  testthat::expect_false( 'glcm_mean' %in% names(init$MODULE) )
  testthat::expect_false( 'glcm_mean' %in% names(reticulate::py_run_string("pass")) )
})
