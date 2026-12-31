# Changelog

## fastGLCM 1.1.0

- **Results change for diagonal angles**: the *fastGLCM_Rcpp()* function
  returned wrong features for most values of the *angle* parameter that
  are not a multiple of 90 degrees. For instance an angle of 45 degrees
  gave the features of 0 degrees, and with an angle of 135 degrees each
  pixel was paired with itself (a *contrast* of 0 for the whole image).
  The offset of the pixel pairs is now rounded to the nearest pixel, as
  in the Python code. The features for the angles 0, 90, 180 and 270 are
  the same as before, except for the pixels at the border of the image
- At the border of the image the second pixel of a pixel pair is now the
  nearest pixel of the image, as in the Python code (previously a pixel
  with a value of 0 was assumed). Due to this change the package does
  not link to the *OpenImageR* package any more
- The *fastGLCM_Rcpp()* function gives a warning if the pixel values of
  the *data* are between 0 and 1 (all pixels fall in the same gray
  level; the image must be multiplied by 255) and an error for missing
  values or an invalid *levels* or *kernel_size* parameter
- The *fastGLCM_Rcpp()* function gives an error if the *dir_save*
  directory does not exist or if a file can not be saved (previously it
  returned an empty list without saving the features)
- The *fastglcm* R6 class requires only the *numpy* and
  *opencv-python-headless* Python packages (not *matplotlib* and
  *scikit-image* any more), and they don’t have to be installed
  beforehand: if no Python configuration is selected, then *reticulate*
  (\>= 1.41.0) installs them in a temporary environment the first time
  that the class is used. An existing Python configuration is used as
  before
- The *fastglcm* R6 class does not run the example of the *fast_glcm.py*
  file any more each time that it is initialized, and the
  *GLCM_compute()* method works with its default parameters (previously
  the *levels* and *ks* parameters had to be converted to integers by
  the user)
- I modified the *fast_glcm.py* file of the *GLCM_Python_Code* directory
  (see the comments at the top of the file): the co-occurrence counts
  were limited to 255, which gave wrong features for a kernel size
  (*ks*) of 16 or more. The file is not updated automatically from the
  *<https://github.com/tzm030329/GLCM>* repository any more
- I registered the native routines with *R_forceSymbols()* due to a NOTE
  on CRAN
- I added tests that compare the features of both implementations with
  features computed pixel by pixel in base R
- I removed the `SystemRequirements` from the DESCRIPTION file.

## fastGLCM 1.0.3

CRAN release: 2025-09-14

- I updated the `Makevars` and `Makevars.win` files by adding
  `-DARMA_USE_CURRENT` (see issue:
  <https://github.com/RcppCore/RcppArmadillo/issues/476>)
- I removed the `-mthreads` compilation option from the “Makevars.win”
  file
- I removed the “CXX_STD = CXX11” from the “Makevars” files, and the
  “\[\[Rcpp::plugins(cpp11)\]\]” from the “fastglcm.cpp” file due to the
  following NOTE from CRAN, “NOTE Specified C++11: please drop
  specification unless essential” (see also:
  <https://www.tidyverse.org/blog/2023/03/cran-checks-compiled-code/#note-regarding-systemrequirements-c11>)

## fastGLCM 1.0.2

CRAN release: 2022-09-25

- I fixed a bug in the *‘fastglcm.cpp’* file related to the ‘mean’ and
  ‘std’ methods (if ‘std’ was selected ‘mean’ was returned too, which is
  not expected)

## fastGLCM 1.0.1

CRAN release: 2022-09-04

- I fixed two *clang-UBSAN* warnings related to the *fastglcm.cpp* file.
  The *first* gave: *warning: use of bitwise ‘&’ with boolean operands*
  (The CRAN information page for *clang14* mentions, *“& and \| apply to
  integer types: && and \|\| should be used for booleans”*. The *second*
  was a *runtime error: nan is outside the range of representable values
  of type ‘int’* (integers can not be NaN).
- I’ve added a test case for the Python code of the *fastglcm* R6 class
  that is tested on Github (but not on CRAN)
- I’ve added a github action to update the python code of the
  ‘GLCM_Python_Code’ directory based on the
  ‘<https://github.com/tzm030329/GLCM>’ repository regularly (every
  week)
- I updated the Dockerfile

## fastGLCM 1.0.0

CRAN release: 2022-08-15
